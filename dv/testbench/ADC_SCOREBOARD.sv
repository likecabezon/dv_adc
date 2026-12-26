`ifndef _ADC_SB
`define _ADC_SB

//-------------------------------------------------------------------------
// ADC_SCOREBOARD
//  Recibe del monitor (v_in, código) y lo compara con un ADC ideal de
//  NLEVELS bits, como pide la especificación:
//     LSB    = Vref / 2^N
//     código = floor(v_in / LSB), saturado a 0 y a 2^N - 1
//-------------------------------------------------------------------------
class ADC_SCOREBOARD extends uvm_scoreboard;
  `uvm_component_utils(ADC_SCOREBOARD)

  uvm_analysis_imp #(adc_basic_tr, ADC_SCOREBOARD) imp; // imp recibe las transacciones del monitor y se las pasa a scoreboard

  int unsigned n_ok, n_err, n_skip;
  int unsigned max_print = 20;   // errores que se imprimen uno a uno

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    imp = new("imp", this);
  endfunction

  //---------------------------------------
  // Modelo de referencia: ADC ideal
  //---------------------------------------
  function int unsigned ref_code(real vin, real vref);
    real         x;
    int unsigned code_max;
    code_max = (1 << NLEVELS) - 1; // el numero mas grande que cabe en 2**NLEVELS
    x = vin * (2.0**NLEVELS) / vref;
    if (x <= 0.0)      return 0;
    if (x >= code_max) return code_max;
    return int'($floor(x));
  endfunction

  //---------------------------------------
  // Llamada por el monitor en cada conversión
  //---------------------------------------
  function void write(adc_basic_tr tr);
    int unsigned esperado;

    if (!tr.estable) begin   // v_in cambió durante la conversión: no se compara
      n_skip++;
      return;
    end

    esperado = ref_code(tr.v_in, tr.v_ref);
    if (tr.code === esperado[NLEVELS-1:0]) begin
      n_ok++;
      `uvm_info("ADC_SB", $sformatf("OK  v_in=%0.6f V -> code=%0d", tr.v_in, tr.code), UVM_HIGH)
    end else begin
      n_err++;
      if (n_err <= max_print)
        `uvm_error("ADC_SB", $sformatf("v_in=%0.6f V: code %0d, expected %0d (LSB = %0.3f mV)",
                                       tr.v_in, tr.code, esperado,
                                       tr.v_ref / (2.0**NLEVELS) * 1.0e3))
    end
  endfunction

  //---------------------------------------
  // Resumen al final
  //---------------------------------------
  function void report_phase(uvm_phase phase);
    `uvm_info("ADC_SB", $sformatf("Conversions: %0d OK, %0d wrong, %0d not compared (input changing)",
                                  n_ok, n_err, n_skip), UVM_NONE)
    if (n_err > max_print)
      `uvm_error("ADC_SB", $sformatf("%0d wrong conversions in total (only the first %0d were printed)",
                                     n_err, max_print))
    if (n_ok + n_err == 0)
      `uvm_warning("ADC_SB", "no conversion was compared")
  endfunction

endclass : ADC_SCOREBOARD

`endif // _ADC_SB
