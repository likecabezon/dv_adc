//-------------------------------------------------------------------------
// test_fuera_rango
//  v_in < 0 y v_in > Vref. Un ADC ideal debería saturar a 0 y a 2^N-1.
//-------------------------------------------------------------------------
class test_fuera_rango extends base_test;
  `uvm_component_utils(test_fuera_rango)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    adc_seq_fuera_rango seq;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST FUERA DE RANGO **", UVM_LOW)
    wait_unreset();

    seq = adc_seq_fuera_rango::type_id::create("fuera_rango");
    seq.start(env.adc_agt.m_sequencer);

    wait_cycles(2 * (NLEVELS + 2));
    phase.drop_objection(this);
  endtask
endclass : test_fuera_rango
