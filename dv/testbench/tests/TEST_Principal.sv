//-------------------------------------------------------------------------
// test_principal
//  1) rampa por todos los códigos
//  2) valores alrededor de cada umbral
//  3) tensiones aleatorias
//  4) ADC deshabilitado y vuelta a habilitar
//
//  compile.sh test_principal        (sin retardo de conversión)
//  compile.sh -a test_principal     (con +ADC_DELAY)
//-------------------------------------------------------------------------
class test_principal extends base_test;
  `uvm_component_utils(test_principal)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    adc_seq_rampa        rampa;
    adc_seq_bordes       bordes;
    adc_basic_seq_enable aleatorio;
    adc_seq_disable      deshabilitado;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST PRINCIPAL ADC **", UVM_LOW)
    wait_unreset();

    rampa = adc_seq_rampa::type_id::create("rampa");
    rampa.start(env.adc_agt.m_sequencer);

    bordes = adc_seq_bordes::type_id::create("bordes");
    bordes.start(env.adc_agt.m_sequencer);

    aleatorio = adc_basic_seq_enable::type_id::create("aleatorio");
    aleatorio.n_trans = 200;
    aleatorio.start(env.adc_agt.m_sequencer);

    deshabilitado = adc_seq_disable::type_id::create("deshabilitado");
    deshabilitado.start(env.adc_agt.m_sequencer);

    aleatorio = adc_basic_seq_enable::type_id::create("aleatorio_2");
    aleatorio.n_trans = 20;
    aleatorio.start(env.adc_agt.m_sequencer);

    wait_cycles(2 * (NLEVELS + 2));   // deja salir las últimas conversiones
    phase.drop_objection(this);
  endtask
endclass : test_principal
