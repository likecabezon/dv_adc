`include "environment.sv"

//-------------------------------------------------------------------------
// base_test: de aquí heredan todos los tests
//-------------------------------------------------------------------------
class base_test extends uvm_test;

  environment env;
  virtual dut_if #(NLEVELS) vif;

  `uvm_component_utils(base_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = environment::type_id::create("env", this);
    if (!uvm_config_db#(virtual dut_if #(NLEVELS))::get(this, "", "vif", vif))
      `uvm_fatal("NO_VIF", "base_test: interface 'vif' not found in config_db")
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    uvm_top.print_topology();
  endfunction

  // Espera a que se libere el reset (rst_n = 1)
  task wait_unreset();
    wait (vif.rst_n === 1'b1);
    @(posedge vif.clk);
  endtask

  // Espera n ciclos de reloj
  task wait_cycles(int unsigned n);
    repeat (n) @(posedge vif.clk);
  endtask

  //--- Tareas auxiliares añadidas en la Práctica 4 ---

  // Espera a que la última tensión aplicada se haya convertido.
  // Vale con y sin +ADC_DELAY (con retardo, una conversión cada NLEVELS+1 ciclos).
  // Termina en un flanco de bajada: las salidas del ADC ya son estables.
  task esperar_conversion();
    repeat (2 * (NLEVELS + 2)) @(posedge vif.clk);
    @(negedge vif.clk);
  endtask

  // visto = 1 si data_ready vale 1 en algún momento de los próximos max_ciclos
  task ver_dato(output bit visto, input int unsigned max_ciclos = 2 * (NLEVELS + 2));
    visto = 0;
    repeat (max_ciclos) begin
      @(negedge vif.clk);
      if (vif.data_ready === 1'b1) begin
        visto = 1;
        break;
      end
    end
  endtask

  // Reset de n ciclos aplicado desde el test (rst_n activo a nivel bajo).
  // Termina con el reset todavía activo, en un flanco de bajada, para que el
  // test pueda comprobar las salidas; luego lo libera soltar_reset().
  task activar_reset(int unsigned n = 3);
    @(negedge vif.clk);
    vif.rst_n <= 1'b0;
    repeat (n) @(posedge vif.clk);
    @(negedge vif.clk);
  endtask

  task soltar_reset();
    vif.rst_n <= 1'b1;
    @(posedge vif.clk);
  endtask

  //--- Tareas auxiliares añadidas para el vPlan (tests de temporización) ---
  // Estos tests mueven las entradas directamente desde el test, sin
  // secuencia, para poder elegir el ciclo exacto. Solo se usan cuando no hay
  // ninguna secuencia en marcha (el driver está parado en get_next_item y
  // no toca las señales).

  // Cambia v_in y enable en el flanco de bajada (como el driver)
  task aplicar(real vin, bit en);
    @(negedge vif.clk);
    vif.v_in   =  vin;
    vif.enable <= en;
  endtask

  // Latencia que pide la especificación: la conversión dura 1 ciclo
  // (nlevels con +ADC_DELAY) y data_ready sale en el ciclo siguiente
  function int unsigned latencia_esperada();
    return ($test$plusargs("ADC_DELAY") ? NLEVELS : 1) + 1;
  endfunction

  // Periodo entre resultados con enable = 1 (1 sin retardo, nlevels+1 con)
  function int unsigned periodo_esperado();
    return $test$plusargs("ADC_DELAY") ? NLEVELS + 1 : 1;
  endfunction

  // Flancos de subida hasta que se ve data_ready = 1. Llamar justo después
  // de activar enable o de soltar el reset (en un flanco de bajada).
  // ciclos = 0 si no llega en max_ciclos.
  task medir_latencia(output int unsigned ciclos, input int unsigned max_ciclos = 4 * (NLEVELS + 2));
    for (int unsigned i = 1; i <= max_ciclos; i++) begin
      @(negedge vif.clk);
      if (vif.data_ready === 1'b1) begin
        ciclos = i;
        return;
      end
    end
    ciclos = 0;
  endtask

  // Número de ciclos con data_ready = 1 en los próximos n ciclos
  // (= número de conversiones: sin retardo hay una por ciclo y con
  // retardo data_ready es un pulso de 1 ciclo)
  task contar_datos(int unsigned n, output int unsigned datos);
    datos = 0;
    repeat (n) begin
      @(negedge vif.clk);
      if (vif.data_ready === 1'b1) datos++;
    end
  endtask

  // Para tests que solo tienen sentido en un modo: avisa y devuelve 0
  // si no se ha lanzado en el modo que necesitan
  function bit modo_correcto(bit con_retardo);
    if (($test$plusargs("ADC_DELAY") != 0) != con_retardo) begin
      `uvm_warning(get_name(), $sformatf("%s necesita %s: no se ejecuta", get_name(),
                   con_retardo ? "+ADC_DELAY (./compile.sh -a ...)" : "ejecutarse SIN +ADC_DELAY (sin -a)"))
      return 0;
    end
    return 1;
  endfunction

  // Resultado final del test
  function void report_phase(uvm_phase phase);
    uvm_report_server srv;
    int unsigned      n_err;
    srv   = uvm_report_server::get_server();
    n_err = srv.get_severity_count(UVM_ERROR) + srv.get_severity_count(UVM_FATAL);
    if (n_err == 0)
      `uvm_info("RESULT", "** TEST PASSED **", UVM_NONE)
    else
      `uvm_info("RESULT", $sformatf("** TEST FAILED: %0d errors **", n_err), UVM_NONE)
  endfunction

endclass : base_test
