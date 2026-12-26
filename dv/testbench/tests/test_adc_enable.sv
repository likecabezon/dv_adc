//-------------------------------------------------------------------------
// test_adc_enable                                        vPlan: TC-05, TC-07 / F3, F4
//  "Verificar la habilitación/deshabilitación".
//   1) Habilitado con 1 V          -> llega data_ready      (chk_en_dato)
//   2) Deshabilitado               -> no llega data_ready   (chk_dis_sin_dato)
//                                     adc_q a 0             (chk_dis_q_cero)
//   3) Rehabilitado con 1 V        -> vuelve data_ready     (chk_reen_dato)
//   4) Estrés: enable aleatorio (70 % habilitado) en 200 transacciones;
//      lo vigilan las SVA de la interfaz, el monitor y el scoreboard.
//
//  ./compile.sh test_adc_enable       ./compile.sh -a test_adc_enable
//-------------------------------------------------------------------------
class test_adc_enable extends base_test;
  `uvm_component_utils(test_adc_enable)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    adc_seq_valor            seq_on;
    adc_seq_disable          seq_off;
    adc_seq_enable_aleatorio seq_estres;
    bit                      visto;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST HABILITACION ADC **", UVM_LOW)
    wait_unreset();
    seq_on     = adc_seq_valor::type_id::create("seq_on");
    seq_off    = adc_seq_disable::type_id::create("seq_off");
    seq_estres = adc_seq_enable_aleatorio::type_id::create("seq_estres");
    seq_on.valor_uv = 1_000_000;

    // 1) Habilitado
    seq_on.start(env.adc_agt.m_sequencer);
    ver_dato(visto);
    chk_en_dato: assert (visto)
      else `uvm_error(get_name(), "chk_en_dato: con enable = 1 no ha llegado data_ready")

    // 2) Deshabilitado. El driver deja enable = 0 al acabar la secuencia.
    //    Se espera NLEVELS+2 ciclos por si había una conversión en marcha (ADC_DELAY).
    seq_off.start(env.adc_agt.m_sequencer);
    wait_cycles(NLEVELS + 2);
    ver_dato(visto);
    chk_dis_sin_dato: assert (!visto)
      else `uvm_error(get_name(), "chk_dis_sin_dato: data_ready = 1 con el ADC deshabilitado")
    // Comportamiento del modelo (adc_q <= 0 si !enable); la spec no lo dice: confirmar.
    chk_dis_q_cero: assert (vif.adc_q == 0)
      else `uvm_error(get_name(), $sformatf("chk_dis_q_cero: adc_q = %0d con el ADC deshabilitado", vif.adc_q))

    // 3) Rehabilitado
    seq_on.start(env.adc_agt.m_sequencer);
    ver_dato(visto);
    chk_reen_dato: assert (visto)
      else `uvm_error(get_name(), "chk_reen_dato: tras volver a habilitar no ha llegado data_ready")

    // 4) Estrés
    seq_estres.n_trans = 200;
    seq_estres.start(env.adc_agt.m_sequencer);

    esperar_conversion();
    phase.drop_objection(this);
  endtask
endclass : test_adc_enable
