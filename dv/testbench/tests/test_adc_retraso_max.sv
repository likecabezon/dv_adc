//-------------------------------------------------------------------------
// test_adc_retraso_max                          vPlan: 3.1.2 / chk 3.1.3
//  "Retraso máximo": el ADC con +ADC_DELAY. La conversión dura NLEVELS
//  ciclos y data_ready sale en el siguiente: latencia NLEVELS+1 ciclos
//  (chk_latencia), en los mismos tres casos que test_adc_retraso_min, del
//  que hereda. Además comprueba que, con enable = 1, sale exactamente un
//  dato cada NLEVELS+1 ciclos (chk_frecuencia_max).
//
//  ./compile.sh -a test_adc_retraso_max
//-------------------------------------------------------------------------
class test_adc_retraso_max extends test_adc_retraso_min;
  `uvm_component_utils(test_adc_retraso_max)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function bit con_retardo();
    return 1;
  endfunction

  virtual task medir_casos();
    int unsigned datos;
    super.medir_casos();      // los tres casos de latencia
    // Seguimos habilitados: 5 periodos -> 5 datos
    contar_datos(5 * periodo_esperado(), datos);
    chk_frecuencia_max: assert (datos == 5)
      else `uvm_error(get_name(), $sformatf("chk_frecuencia_max: %0d datos en %0d ciclos, esperados 5",
                                            datos, 5 * periodo_esperado()))
  endtask
endclass : test_adc_retraso_max
