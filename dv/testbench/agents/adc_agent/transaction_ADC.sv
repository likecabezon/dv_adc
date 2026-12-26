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
  rand int  v_ref_uv;         // tensión de referencia en microvoltios (5 V por defecto; un test puede cambiarla)
  real      v_ref = VREF;     // tensión de referencia en V (se calcula en post_randomize)

  //lo rellena el monitor ---
  logic [NLEVELS-1:0] code;         // valor de adc_q
  logic               data_ready;   // valor de data_ready al muestrear
  bit                 estable;      // 1 si v_in no cambió durante la conversión (en el scoreboard solo se debe comprobar la estable)

  // soft: las secuencias pueden pedir otra cosa con `uvm_do_with
  constraint c_enable { soft enable == 1'b1; }
  constraint c_rango  { soft v_in_uv inside {[0 : v_ref_uv]}; }   // entrada dentro del rango de la referencia
  
  // c_vref va DESPUÉS de c_rango a propósito: entre dos soft que chocan gana
  // la declarada después. Así, si una secuencia fuerza Vin fuera de rango,
  // se descarta c_rango y la referencia sigue en 5 V (no se mueve Vref).

  constraint c_vref   { soft v_ref_uv == VREF_UV; }               // 5 V salvo que la secuencia pida otra

  `uvm_object_utils_begin(adc_basic_tr) // registro en factory. Permite instanciar la clase con create
    `uvm_field_int (enable,     UVM_ALL_ON) // añade a lista de campos conocidos y permite que se puedan usar funciones propias como print, etc
    `uvm_field_int (v_in_uv,    UVM_ALL_ON)
    `uvm_field_real(v_in,       UVM_ALL_ON)
    `uvm_field_int (v_ref_uv,   UVM_ALL_ON)
    `uvm_field_real(v_ref,      UVM_ALL_ON)
    `uvm_field_int (code,       UVM_ALL_ON)
    `uvm_field_int (data_ready, UVM_ALL_ON)
    `uvm_field_int (estable,    UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "adc_basic_tr");
    super.new(name); // llama al constructor de la clase padre
  endfunction

  function void post_randomize();
    v_in  = v_in_uv  / 1.0e6;
    v_ref = v_ref_uv / 1.0e6;
  endfunction

  function string convert2string();
    return $sformatf("enable=%0b v_in=%0.6f V code=%0d data_ready=%0b",
                     enable, v_in, code, data_ready);
  endfunction

endclass : adc_basic_tr

`endif // _ADC_TR
