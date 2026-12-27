//-------------------------------------------------------------------------
// test_adc_aborto                      vPlan: 4.1.1 / chk 4.1.2 / cov 4.1.3
//  "Aborto en mitad de la conversión" (necesita +ADC_DELAY: sin retardo la
//  conversión dura un ciclo y no tiene "mitad").
//  Para cada fase j = 0 .. NLEVELS de una conversión (j flancos después de
//  empezar), se baja enable:
//   - chk_abort_sin_dr (4.1.2): esa conversión no da data_ready
//     (y la SVA chk_dis_sin_dr de la interfaz lo vigila en cada ciclo)
//   - chk_abort_q_cero: adc_q = 0 con el ADC deshabilitado (comportamiento
//     del modelo; la especificación no lo dice: confirmar)
//   - chk_abort_recupera: al volver a habilitar con otra tensión, la
//     conversión empieza de cero: latencia completa y valor de la tensión
//     nueva, sin restos de la abortada
//  La cobertura de la fase en la que cae enable es cg_aborto (interfaz).
//
//  ./compile.sh -a test_adc_aborto
//-------------------------------------------------------------------------
class test_adc_aborto extends base_test;
  `uvm_component_utils(test_adc_aborto)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // Tensión aleatoria en [0, Vref]
  function real v_aleatoria();
    return $urandom_range(VREF_UV) / 1.0e6;
  endfunction

  // Deja el ADC convirtiendo y espera a un data_ready. Termina en el flanco
  // de bajada en que se ve el dato: el flanco de subida siguiente empieza
  // una conversión nueva (fase 0).
  task sincronizar(real vin, output bit ok);
    int unsigned ciclos;
    aplicar(vin, 1);
    medir_latencia(ciclos);
    ok = (ciclos != 0);
    if (!ok) `uvm_error(get_name(), "test_adc_aborto: con enable = 1 no llega data_ready")
  endtask

  task run_phase(uvm_phase phase);
    real         v1, v2;
    int unsigned ciclos, esperado;
    bit          ok, visto;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST ABORTO DE CONVERSION ADC **", UVM_LOW)
    if (!modo_correcto(1)) begin
      phase.drop_objection(this);
      return;
    end
    wait_unreset();

    for (int unsigned j = 0; j <= NLEVELS; j++) begin
      v1 = v_aleatoria();
      v2 = v_aleatoria();
      sincronizar(v1, ok);
      if (!ok) break;

      // Avanzar hasta la fase j de la conversión siguiente y bajar enable
      repeat (j + 1) @(negedge vif.clk);
      vif.enable <= 1'b0;
      `uvm_info(get_name(), $sformatf("enable baja en la fase %0d", j), UVM_MEDIUM)

      ver_dato(visto, NLEVELS + 2);
      chk_abort_sin_dr: assert (!visto)
        else `uvm_error(get_name(), $sformatf("chk_abort_sin_dr: fase %0d, la conversión abortada ha dado data_ready", j))
      chk_abort_q_cero: assert (vif.adc_q == 0)
        else `uvm_error(get_name(), $sformatf("chk_abort_q_cero: fase %0d, adc_q = %0d con el ADC deshabilitado",
                                              j, vif.adc_q))

      // Volver a habilitar con otra tensión
      esperado = env.adc_sb.ref_code(v2, VREF);
      aplicar(v2, 1);
      medir_latencia(ciclos);
      chk_abort_recupera: assert (ciclos == latencia_esperada() && vif.adc_q == esperado)
        else `uvm_error(get_name(), $sformatf("chk_abort_recupera: fase %0d, primer dato a los %0d ciclos (esperados %0d) con adc_q = %0d (esperado %0d)",
                                              j, ciclos, latencia_esperada(), vif.adc_q, esperado))
      aplicar(v2, 0);
      wait_cycles(3);
    end

    phase.drop_objection(this);
  endtask
endclass : test_adc_aborto
