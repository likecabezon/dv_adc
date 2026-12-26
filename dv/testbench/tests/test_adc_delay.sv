//-------------------------------------------------------------------------
// test_adc_delay                                         vPlan: TC-08 / F7
//  "Usar el plusarg para añadir delay en las conversiones y comprobar que
//   la conversión ocurre en el momento adecuado (y con el valor correcto)".
//   - Estímulo: rampa por todos los códigos + 100 tensiones aleatorias
//   - Momento adecuado: checker directo en el test, que mide 20 periodos
//     entre data_ready y comprueba que son NLEVELS+1 ciclos. (Además, en
//     la interfaz están chk_pulso_delay y chk_periodo_delay.)
//   - Valor correcto: el scoreboard, con la latencia de NLEVELS ciclos
//     que aplica el monitor.
//  Necesita +ADC_DELAY: sin él, avisa y termina sin hacer nada.
//
//  ./compile.sh -a test_adc_delay
//-------------------------------------------------------------------------
class test_adc_delay extends base_test;
  `uvm_component_utils(test_adc_delay)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // Espera un flanco de subida de data_ready, como mucho 4 conversiones.
  // Sin este límite, si data_ready no llegara nunca el test no acabaría.
  task esperar_flanco_dr(output bit ok);
    ok = 0;
    fork begin
      fork
        begin @(posedge vif.data_ready); ok = 1; end
        repeat (4 * (NLEVELS + 1)) @(posedge vif.clk);
      join_any
      disable fork;
    end join
  endtask

  // Mide n periodos entre flancos de subida de data_ready
  task medir_periodos(int unsigned n);
    realtime t_clk0, t_clk1, periodo_clk, t_ant, t;
    int      ciclos;
    bit      ok;
    // periodo del reloj (para pasar de tiempo a ciclos)
    @(posedge vif.clk); t_clk0 = $realtime;
    @(posedge vif.clk); t_clk1 = $realtime;
    periodo_clk = t_clk1 - t_clk0;

    esperar_flanco_dr(ok);
    if (!ok) begin
      `uvm_error(get_name(), "chk_delay_periodo: data_ready no llega con el ADC habilitado")
      return;
    end
    t_ant = $realtime;
    repeat (n) begin
      esperar_flanco_dr(ok);
      if (!ok) begin
        `uvm_error(get_name(), "chk_delay_periodo: data_ready no llega con el ADC habilitado")
        return;
      end
      t = $realtime;
      ciclos = int'((t - t_ant) / periodo_clk);
      chk_delay_periodo: assert (ciclos == NLEVELS + 1)
        else `uvm_error(get_name(), $sformatf("chk_delay_periodo: %0d ciclos entre conversiones, esperados %0d",
                                              ciclos, NLEVELS + 1))
      t_ant = t;
    end
    `uvm_info(get_name(), $sformatf("%0d periodos de conversión medidos", n), UVM_LOW)
  endtask

  task run_phase(uvm_phase phase);
    adc_seq_rampa        rampa;
    adc_basic_seq_enable aleatorio;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST RETARDO ADC **", UVM_LOW)

    if (!$test$plusargs("ADC_DELAY")) begin
      `uvm_warning(get_name(), "test_adc_delay necesita +ADC_DELAY (./compile.sh -a test_adc_delay): no se ejecuta")
      phase.drop_objection(this);
      return;
    end

    wait_unreset();
    rampa     = adc_seq_rampa::type_id::create("rampa");
    aleatorio = adc_basic_seq_enable::type_id::create("aleatorio");
    aleatorio.n_trans = 100;

    fork
      begin                                   // estímulo
        rampa.start(env.adc_agt.m_sequencer);
        aleatorio.start(env.adc_agt.m_sequencer);
      end
      medir_periodos(20);                     // checker del momento de la conversión
    join

    esperar_conversion();
    phase.drop_objection(this);
  endtask
endclass : test_adc_delay
