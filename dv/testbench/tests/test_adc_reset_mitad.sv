//-------------------------------------------------------------------------
// test_adc_reset_mitad          vPlan: 4.2.1 / chk 4.2.2, 4.2.3 / cov 4.2.4
//  "Reseteo en mitad de conversión" (necesita +ADC_DELAY).
//  Para cada fase j = 0 .. NLEVELS de una conversión se activa el reset
//  durante 2 ciclos, con enable = 1 todo el tiempo:
//   - chk_rstm_salida (4.2.2): adc_q = 0 durante el reset
//   - chk_rstm_dr (4.2.3): data_ready = 0 durante el reset
//   - chk_rstm_recupera: tras soltar el reset la conversión empieza de
//     cero: latencia completa y valor de la tensión nueva (no sale el
//     resultado de la conversión interrumpida)
//  En la interfaz, chk_reset_q y chk_reset_dr lo vigilan en cada ciclo.
//  La cobertura de la fase en la que llega el reset es cg_reset_fase.
//
//  ./compile.sh -a test_adc_reset_mitad
//-------------------------------------------------------------------------
class test_adc_reset_mitad extends test_adc_aborto;   // reutiliza sincronizar() y v_aleatoria()
  `uvm_component_utils(test_adc_reset_mitad)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    real         v1, v2;
    int unsigned ciclos, esperado;
    bit          ok;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST RESET EN MITAD DE CONVERSION ADC **", UVM_LOW)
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

      // Avanzar hasta la fase j y activar el reset (enable sigue a 1)
      repeat (j + 1) @(negedge vif.clk);
      vif.rst_n <= 1'b0;
      vif.v_in   = v2;                 // tensión nueva para después del reset
      `uvm_info(get_name(), $sformatf("reset en la fase %0d", j), UVM_MEDIUM)

      repeat (2) begin
        @(negedge vif.clk);
        chk_rstm_salida: assert (vif.adc_q === '0)
          else `uvm_error(get_name(), $sformatf("chk_rstm_salida: fase %0d, adc_q = %0d en reset", j, vif.adc_q))
        chk_rstm_dr: assert (vif.data_ready === 1'b0)
          else `uvm_error(get_name(), $sformatf("chk_rstm_dr: fase %0d, data_ready = %b en reset", j, vif.data_ready))
      end

      // Soltar el reset y medir el primer dato
      esperado = env.adc_sb.ref_code(v2, VREF);
      vif.rst_n <= 1'b1;
      medir_latencia(ciclos);
      chk_rstm_recupera: assert (ciclos == latencia_esperada() && vif.adc_q == esperado)
        else `uvm_error(get_name(), $sformatf("chk_rstm_recupera: fase %0d, primer dato a los %0d ciclos (esperados %0d) con adc_q = %0d (esperado %0d)",
                                              j, ciclos, latencia_esperada(), vif.adc_q, esperado))
      aplicar(v2, 0);
      wait_cycles(3);
    end

    phase.drop_objection(this);
  endtask
endclass : test_adc_reset_mitad
