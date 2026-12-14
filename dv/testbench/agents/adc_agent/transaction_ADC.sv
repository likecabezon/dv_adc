`ifndef _ADC_TR
`define _ADC_TR

//-------------------------------------------------------------------------
// adc_basic_tr
//  Una misma clase para el estímulo (secuencia -> driver) y para lo
//  observado (monitor -> scoreboard).
//-------------------------------------------------------------------------
class adc_basic_tr extends uvm_sequence_item;

  //--- Estímulo: lo genera la secuencia y lo aplica el driver ---
  rand bit  enable;
  rand int  v_in_uv;          // tensión de entrada en microvoltios (las variables real no pueden ser rand)
  real      v_in;             // tensión de entrada en V (se calcula en post_randomize)
  real      v_ref = VREF;     // tensión de referencia (fija, 5 V)

  //--- Observación: lo rellena el monitor ---
  logic [NLEVELS-1:0] code;         // valor de adc_q
  logic               data_ready;   // valor de data_ready al muestrear
  bit                 estable;      // 1 si v_in no cambió durante la conversión (el scoreboard sólo compara éstas)

  // soft: las secuencias pueden pedir otra cosa con `uvm_do_with
  constraint c_enable { soft enable == 1'b1; }
  constraint c_rango  { soft v_in_uv inside {[0 : VREF_UV]}; }

  `uvm_object_utils_begin(adc_basic_tr)
    `uvm_field_int (enable,     UVM_ALL_ON)
    `uvm_field_int (v_in_uv,    UVM_ALL_ON)
    `uvm_field_real(v_in,       UVM_ALL_ON)
    `uvm_field_real(v_ref,      UVM_ALL_ON)
    `uvm_field_int (code,       UVM_ALL_ON)
    `uvm_field_int (data_ready, UVM_ALL_ON)
    `uvm_field_int (estable,    UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "adc_basic_tr");
    super.new(name);
  endfunction

  function void post_randomize();
    v_in = v_in_uv / 1.0e6;
  endfunction

  function string convert2string();
    return $sformatf("enable=%0b v_in=%0.6f V code=%0d data_ready=%0b",
                     enable, v_in, code, data_ready);
  endfunction

endclass : adc_basic_tr

`endif // _ADC_TR
