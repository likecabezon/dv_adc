//-------------------------------------------------------------------------
// test_adc_random                               vPlan: 3.2.2
//  "Test V random": N_TRANS tensiones aleatorias en [0, Vref] con el ADC
//  habilitado. El scoreboard compara cada conversión; las SVA de la
//  interfaz vigilan la señalización (3.2.3, 3.2.4).
//  chk_random_comparadas: el scoreboard ha comparado al menos una
//  conversión por tensión (menos 2, por las del principio y el final).
//
//  ./compile.sh test_adc_random         ./compile.sh -a test_adc_random
//  Con otra semilla: ./compile.sh -s 1234 test_adc_random
//-------------------------------------------------------------------------
class test_adc_random extends base_test;
  `uvm_component_utils(test_adc_random)

  int unsigned n_trans = 300;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    adc_basic_seq_enable aleatorio;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST V RANDOM ADC **", UVM_LOW)
    wait_unreset();

    aleatorio = adc_basic_seq_enable::type_id::create("aleatorio");
    aleatorio.n_trans = n_trans;
    aleatorio.start(env.adc_agt.m_sequencer);
    esperar_conversion();

    chk_random_comparadas: assert (env.adc_sb.n_ok + env.adc_sb.n_err >= n_trans - 2)
      else `uvm_error(get_name(), $sformatf("chk_random_comparadas: %0d conversiones comparadas para %0d tensiones",
                                            env.adc_sb.n_ok + env.adc_sb.n_err, n_trans))
    phase.drop_objection(this);
  endtask
endclass : test_adc_random
