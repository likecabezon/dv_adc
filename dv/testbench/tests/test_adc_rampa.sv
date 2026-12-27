//-------------------------------------------------------------------------
// test_adc_rampa                                vPlan: 3.2.1 (y 2.1 linealidad)
//  "Test rampa": una rampa por el centro de todos los escalones.
//   - El scoreboard compara cada conversión con el ADC ideal.
//   - chk_rampa_monotona: los códigos nunca bajan y suben de uno en uno
//     (función de transferencia monótona y sin códigos saltados).
//   - chk_rampa_codigos: aparecen los 2^N códigos.
//   - chk_rampa_comparadas: el scoreboard ha comparado algo.
//  La cobertura de códigos es cg_codigos (interfaz).
//
//  ./compile.sh test_adc_rampa          ./compile.sh -a test_adc_rampa
//-------------------------------------------------------------------------
class test_adc_rampa extends base_test;
  `uvm_component_utils(test_adc_rampa)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    adc_seq_rampa rampa;
    bit           visto[int unsigned];   // códigos que han salido (array asociativo)
    int           anterior = -1;
    bit           fin = 0;

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST RAMPA ADC **", UVM_LOW)
    wait_unreset();
    rampa = adc_seq_rampa::type_id::create("rampa");

    fork
      begin                                     // estímulo
        rampa.start(env.adc_agt.m_sequencer);
        esperar_conversion();
        fin = 1;
      end
      while (!fin) begin                        // registro de códigos
        @(negedge vif.clk);
        if (vif.data_ready === 1'b1 && !$isunknown(vif.adc_q)) begin
          if (anterior >= 0) begin
            chk_rampa_monotona: assert (vif.adc_q == anterior || vif.adc_q == anterior + 1)
              else `uvm_error(get_name(), $sformatf("chk_rampa_monotona: código %0d tras %0d",
                                                    vif.adc_q, anterior))
          end
          anterior = vif.adc_q;
          visto[vif.adc_q] = 1;
        end
      end
    join

    chk_rampa_codigos: assert (visto.num() == (1 << NLEVELS))
      else `uvm_error(get_name(), $sformatf("chk_rampa_codigos: han salido %0d códigos distintos de %0d",
                                            visto.num(), 1 << NLEVELS))
    chk_rampa_comparadas: assert (env.adc_sb.n_ok + env.adc_sb.n_err > 0)
      else `uvm_error(get_name(), "chk_rampa_comparadas: el scoreboard no ha comparado ninguna conversión")

    phase.drop_objection(this);
  endtask
endclass : test_adc_rampa
