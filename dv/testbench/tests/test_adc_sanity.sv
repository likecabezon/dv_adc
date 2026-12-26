//-------------------------------------------------------------------------
// test_adc_sanity                                        vPlan: TC-00 / F1, F2
//  Test directo de humo: tres tensiones conocidas, con un checker directo
//  (assert con label) para cada una. Si este falla, no merece la pena
//  lanzar el resto.
//     0 V          -> código 0
//     Vref/2 = 2,5 V -> código 2^(N-1)   = 128
//     Vref   = 5 V   -> código 2^N - 1   = 255 (saturación)
//  Además el scoreboard compara todas las conversiones.
//
//  ./compile.sh test_adc_sanity       ./compile.sh -a test_adc_sanity
//-------------------------------------------------------------------------
class test_adc_sanity extends base_test;
  `uvm_component_utils(test_adc_sanity)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    adc_seq_valor seq;
    int unsigned  mitad = 1 << (NLEVELS - 1);       // 128
    int unsigned  fondo = (1 << NLEVELS) - 1;       // 255

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST SANITY ADC **", UVM_LOW)
    wait_unreset();
    seq = adc_seq_valor::type_id::create("seq");

    // 0 V
    seq.valor_uv = 0;
    seq.start(env.adc_agt.m_sequencer);
    esperar_conversion();
    chk_sanity_cero: assert (vif.adc_q == 0)
      else `uvm_error(get_name(), $sformatf("chk_sanity_cero: 0 V -> adc_q = %0d, esperado 0", vif.adc_q))

    // Vref / 2
    seq.valor_uv = VREF_UV / 2;
    seq.start(env.adc_agt.m_sequencer);
    esperar_conversion();
    chk_sanity_mitad: assert (vif.adc_q == mitad)
      else `uvm_error(get_name(), $sformatf("chk_sanity_mitad: %0.3f V -> adc_q = %0d, esperado %0d",
                                            VREF / 2, vif.adc_q, mitad))

    // Vref
    seq.valor_uv = VREF_UV;
    seq.start(env.adc_agt.m_sequencer);
    esperar_conversion();
    chk_sanity_fondo: assert (vif.adc_q == fondo)
      else `uvm_error(get_name(), $sformatf("chk_sanity_fondo: %0.3f V -> adc_q = %0d, esperado %0d",
                                            VREF, vif.adc_q, fondo))

    phase.drop_objection(this);
  endtask
endclass : test_adc_sanity
