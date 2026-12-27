//-------------------------------------------------------------------------
// test_adc_retraso_min                          vPlan: 3.1.1 / chk 3.1.3
//  "Retraso mínimo": el ADC sin +ADC_DELAY. La conversión dura 1 ciclo y
//  data_ready sale en el siguiente, así que desde que el ADC ve enable = 1
//  hasta el dato pasan 2 flancos (chk_latencia). Se mide en tres casos:
//   a) habilitando desde parado
//   b) soltando un reset con enable = 1
//   c) rehabilitando tras una conversión con otra tensión: el primer dato
//      tiene que ser de la tensión nueva, no el resto de la anterior
//      (chk_latencia_valor)
//  Los estímulos se aplican desde el test (tarea aplicar de base_test) para
//  controlar el ciclo exacto.
//  test_adc_retraso_max hereda de este test y hace lo mismo con +ADC_DELAY.
//
//  ./compile.sh test_adc_retraso_min          (sin -a)
//-------------------------------------------------------------------------
class test_adc_retraso_min extends base_test;
  `uvm_component_utils(test_adc_retraso_min)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // Modo que necesita el test (lo cambia test_adc_retraso_max)
  virtual function bit con_retardo();
    return 0;
  endfunction

  // Comprueba la latencia medida y el valor del primer dato
  function void comprobar(string caso, int unsigned ciclos, real vin);
    int unsigned esperado = env.adc_sb.ref_code(vin, VREF);
    chk_latencia: assert (ciclos == latencia_esperada())
      else `uvm_error(get_name(), $sformatf("chk_latencia (%s): data_ready a los %0d ciclos, esperados %0d%s",
                                            caso, ciclos, latencia_esperada(),
                                            ciclos == 0 ? " (no ha llegado)" : ""))
    chk_latencia_valor: assert (ciclos == 0 || vif.adc_q == esperado)
      else `uvm_error(get_name(), $sformatf("chk_latencia_valor (%s): primer dato adc_q = %0d, esperado %0d (%0.3f V)",
                                            caso, vif.adc_q, esperado, vin))
    `uvm_info(get_name(), $sformatf("%s: latencia = %0d ciclos", caso, ciclos), UVM_LOW)
  endfunction

  // Los tres casos de latencia
  virtual task medir_casos();
    int unsigned ciclos;

    // a) Habilitar desde parado
    aplicar(1.0, 0);
    wait_cycles(3);
    aplicar(1.0, 1);
    medir_latencia(ciclos);
    comprobar("habilitar", ciclos, 1.0);

    // b) Soltar el reset con enable = 1 (y otra tensión)
    activar_reset(3);
    vif.v_in  = 2.0;
    vif.rst_n <= 1'b1;
    medir_latencia(ciclos);
    comprobar("tras reset", ciclos, 2.0);

    // c) Deshabilitar, cambiar la tensión y rehabilitar
    aplicar(2.0, 0);
    wait_cycles(3);
    aplicar(4.0, 1);
    medir_latencia(ciclos);
    comprobar("rehabilitar", ciclos, 4.0);
  endtask

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    `uvm_info(get_name(), $sformatf("  ** TEST RETRASO %s ADC **", con_retardo() ? "MAXIMO" : "MINIMO"), UVM_LOW)
    if (modo_correcto(con_retardo())) begin
      wait_unreset();
      medir_casos();
      aplicar(4.0, 0);
      wait_cycles(4);
    end
    phase.drop_objection(this);
  endtask
endclass : test_adc_retraso_min
