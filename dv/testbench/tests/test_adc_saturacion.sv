//-------------------------------------------------------------------------
// test_adc_saturacion                          vPlan: 2.2.1 / chk 2.2.2
//  "Testeo de saturación" y "Saturación limpia".
//   Por encima de Vref el código satura a 2^N-1 y por debajo de 0 V a 0,
//   siempre con data_ready y sin X (chk_sat_alta, chk_sat_baja; y la SVA
//   chk_q_valido de la interfaz). "Limpia": al volver al rango, la primera
//   conversión ya es correcta, sin restos de la saturación (chk_sat_recupera).
//  El scoreboard compara además todas las conversiones.
//
//  ./compile.sh test_adc_saturacion     ./compile.sh -a test_adc_saturacion
//-------------------------------------------------------------------------
class test_adc_saturacion extends base_test;
  `uvm_component_utils(test_adc_saturacion)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // Aplica una tensión, espera su conversión y devuelve el código
  task convertir(adc_seq_valor seq, int v_uv, output bit visto, output int unsigned codigo);
    seq.valor_uv = v_uv;
    seq.start(env.adc_agt.m_sequencer);
    esperar_conversion();
    ver_dato(visto);                 // se queda en el flanco con data_ready = 1
    codigo = vif.adc_q;
  endtask

  task run_phase(uvm_phase phase);
    adc_seq_valor seq;
    int           altas_uv[4] = '{VREF_UV, VREF_UV + 1, VREF_UV + VREF_UV / 2, 2 * VREF_UV};
    int           bajas_uv[4] = '{0, -1, -1_000_000, -VREF_UV};
    int unsigned  fondo = (1 << NLEVELS) - 1;
    int unsigned  mitad = 1 << (NLEVELS - 1);
    int unsigned  codigo;
    bit           visto;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST SATURACION ADC **", UVM_LOW)
    wait_unreset();
    seq = adc_seq_valor::type_id::create("seq");

    // Saturación por arriba
    foreach (altas_uv[i]) begin
      convertir(seq, altas_uv[i], visto, codigo);
      chk_sat_alta: assert (visto && codigo == fondo)
        else `uvm_error(get_name(), $sformatf("chk_sat_alta: %0.6f V -> data_ready visto = %0b, adc_q = %0d, esperado %0d",
                                              altas_uv[i] / 1.0e6, visto, codigo, fondo))
    end
    // Vuelta al rango
    convertir(seq, VREF_UV / 2, visto, codigo);
    chk_sat_recupera: assert (visto && codigo == mitad)
      else `uvm_error(get_name(), $sformatf("chk_sat_recupera: tras saturar arriba, Vref/2 -> adc_q = %0d, esperado %0d",
                                            codigo, mitad))

    // Saturación por abajo
    foreach (bajas_uv[i]) begin
      convertir(seq, bajas_uv[i], visto, codigo);
      chk_sat_baja: assert (visto && codigo == 0)
        else `uvm_error(get_name(), $sformatf("chk_sat_baja: %0.6f V -> data_ready visto = %0b, adc_q = %0d, esperado 0",
                                              bajas_uv[i] / 1.0e6, visto, codigo))
    end
    // Vuelta al rango
    convertir(seq, VREF_UV / 2, visto, codigo);
    chk_sat_recupera_baja: assert (visto && codigo == mitad)
      else `uvm_error(get_name(), $sformatf("chk_sat_recupera_baja: tras saturar abajo, Vref/2 -> adc_q = %0d, esperado %0d",
                                            codigo, mitad))

    phase.drop_objection(this);
  endtask
endclass : test_adc_saturacion
