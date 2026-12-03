`ifndef _ADC_TR
`define _ADC_TR

class adc_basic_tr extends uvm_sequence_item;
  real v_ref = 5;
  
  rand logic enable;
  logic [nlevels-1:0] code;
  logic data_ready;
  
  
  rand real v_in;  //input voltage
  
  `uvm_object_utils_begin(adc_basic_tr)  
    `uvm_field_int(enable, UVM_ALL_ON)
    `uvm_field_real(v_ref, UVM_ALL_ON)
    `uvm_field_real(v_in, UVM_ALL_ON)
  `uvm_object_utils_end
   
  function new(string name="adc_basic_tr" );
    super.new(name);
  endfunction

  constraint v_in_range { v_in >= 0; v_in <= v_ref; };

endclass : adc_basic_tr

`endif // _ADC_TR