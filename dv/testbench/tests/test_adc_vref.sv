//-------------------------------------------------------------------------
// test_adc_vref                                          vPlan: TC-09 / F1, F2
//  "Comprobar cambiando la referencia". Para cada Vref (5; 3,3; 2,5; 1 V):
//   - tensiones aleatorias en [0, Vref] + los extremos (0, Vref - 1 uV, Vref):
//     las compara el scoreboard (su modelo usa la Vref de cada conversión)
//   - checker directo: Vin = Vref/2 tiene que dar 2^(N-1) = 128 con
//     CUALQUIER referencia (el código depende de Vin/Vref)
//  Nota: el modelo no tiene pines de alimentación ni de GND (v_zero es un
//  parámetro interno), así que a nivel de bloque solo se puede variar Vref.
//
//  ./compile.sh test_adc_vref         ./compile.sh -a test_adc_vref
//-------------------------------------------------------------------------
class test_adc_vref extends base_test;
  `uvm_component_utils(test_adc_vref)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    adc_seq_vref  seq_vref;
    adc_seq_valor seq_mitad;
    int           vrefs_uv[4] = '{5_000_000, 3_300_000, 2_500_000, 1_000_000};
    int unsigned  mitad = 1 << (NLEVELS - 1);

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST REFERENCIA ADC **", UVM_LOW)
    wait_unreset();

    seq_vref  = adc_seq_vref::type_id::create("seq_vref");
    seq_mitad = adc_seq_valor::type_id::create("seq_mitad");

    foreach (vrefs_uv[i]) begin
      // Tensiones aleatorias y extremos con esta referencia (scoreboard)
      seq_vref.vref_uv = vrefs_uv[i];
      seq_vref.n_trans = 50;
      seq_vref.start(env.adc_agt.m_sequencer);

      // Checker directo: Vref/2 -> 128. Vref/2 cae justo en el umbral del 128;
      // con estas cuatro referencias Vin*256/Vref da exactamente 128.0 en coma flotante.
      seq_mitad.vref_uv  = vrefs_uv[i];
      seq_mitad.valor_uv = vrefs_uv[i] / 2;
      seq_mitad.start(env.adc_agt.m_sequencer);
      esperar_conversion();
      chk_vref_mitad: assert (vif.adc_q == mitad)
        else `uvm_error(get_name(), $sformatf("chk_vref_mitad: Vref = %0.3f V, Vin = Vref/2 -> adc_q = %0d, esperado %0d",
                                              vrefs_uv[i] / 1.0e6, vif.adc_q, mitad))
    end

    phase.drop_objection(this);
  endtask
endclass : test_adc_vref
