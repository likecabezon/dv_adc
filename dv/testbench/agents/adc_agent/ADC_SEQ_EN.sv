`ifndef _ADC_SEQ
`define _SDC_SEQ

`include "transaction_ADC.sv"

class adc_basic_seq_enable extends uvm_sequence#(adc_basic_tr);
  real adc_v_ref;  
  real adc_v_in;  
  bit enable;   
  
  `uvm_object_utils(adc_basic_seq_enable)
  
  function new(string name = "adc_basic_seq_enagle");
    super.new(name);
  endfunction

  virtual task body();
    `uvm_info(get_type_name(), "adc_basic_seq_enable created", UVM_LOW)
    `uvm_do_with(req,{req.enable ==1;}); // Aplicamos las contrins adicionales sobre el itam que se envia al driver
  endtask : body
endclass : adc_basic_seq_enable

`endif // _ADC_SEQ
