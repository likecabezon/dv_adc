//-------------------------------------------------------------------------
// test_adc_senoidal                                      vPlan: TC-01b / F1, F2
//  "Generar una forma de onda a la entrada del ADC y verificar su salida".
//   1) Senoidal de rango completo (0 V .. Vref): 2 periodos x 64 muestras
//   2) Senoidal pequeña y rápida: 1,5 V +- 1 V, 16 muestras por periodo
//  Checker: el scoreboard compara cada conversión con el ADC ideal.
//  Checker directo al final: que el scoreboard haya comparado algo
//  (evita que el test "pase" sin haber comprobado nada).
//
//  ./compile.sh test_adc_senoidal     ./compile.sh -a test_adc_senoidal
//-------------------------------------------------------------------------
class test_adc_senoidal extends base_test;
  `uvm_component_utils(test_adc_senoidal)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    adc_seq_senoidal seno;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST SENOIDAL ADC **", UVM_LOW)
    wait_unreset();

    // 1) Rango completo
    seno = adc_seq_senoidal::type_id::create("seno_completa");
    seno.start(env.adc_agt.m_sequencer);

    // 2) Amplitud pequeña, más rápida
    seno = adc_seq_senoidal::type_id::create("seno_pequena");
    seno.offset_uv            = 1_500_000;
    seno.amplitud_uv          = 1_000_000;
    seno.muestras_por_periodo = 16;
    seno.periodos             = 4;
    seno.start(env.adc_agt.m_sequencer);

    esperar_conversion();
    chk_sen_comparadas: assert (env.adc_sb.n_ok + env.adc_sb.n_err > 0)
      else `uvm_error(get_name(), "chk_sen_comparadas: el scoreboard no ha comparado ninguna conversión")

    phase.drop_objection(this);
  endtask
endclass : test_adc_senoidal
