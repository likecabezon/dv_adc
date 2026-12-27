//-------------------------------------------------------------------------
// test_adc_reset                                         vPlan: TC-06 / F5
//  Reset con conversiones en marcha.
//   - Durante el reset: salidas a 0 (chk_rst_salidas, directo; y las SVA
//     chk_reset_q y chk_reset_dr de la interfaz en todos los ciclos de reset)
//   - Tras el reset: el ADC vuelve a convertir (chk_rst_recupera)
//  Se hacen dos resets: uno de 3 ciclos y otro de 1 ciclo.
//  Con +ADC_DELAY interesa especialmente: el reset llega en mitad de una
//  conversión de NLEVELS ciclos.
//
//  ./compile.sh test_adc_reset        ./compile.sh -a test_adc_reset
//-------------------------------------------------------------------------
class test_adc_reset extends base_test;
  `uvm_component_utils(test_adc_reset)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // Un reset de n ciclos con sus checkers directos
  task reset_y_comprobar(int unsigned n);
    bit visto;
    activar_reset(n);
    chk_rst_salidas: assert (vif.data_ready === 1'b0 && vif.adc_q === '0)
      else `uvm_error(get_name(), $sformatf("chk_rst_salidas: en reset data_ready = %b, adc_q = %0d",
                                            vif.data_ready, vif.adc_q))
    soltar_reset();
    ver_dato(visto);
    chk_rst_recupera: assert (visto)
      else `uvm_error(get_name(), "chk_rst_recupera: tras el reset el ADC no vuelve a convertir")
  endtask

  task run_phase(uvm_phase phase);
    adc_basic_seq_enable aleatorio;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST RESET ADC **", UVM_LOW)
    wait_unreset();
    aleatorio = adc_basic_seq_enable::type_id::create("aleatorio");
    aleatorio.n_trans = 150;

    fork
      aleatorio.start(env.adc_agt.m_sequencer);   // conversiones en marcha
      begin
        wait_cycles(40 + 3);                       // el +3 descoloca el reset respecto a las conversiones
        reset_y_comprobar(3);
        wait_cycles(60 + 5);
        reset_y_comprobar(1);
      end
    join

    esperar_conversion();
    phase.drop_objection(this);
  endtask
endclass : test_adc_reset
