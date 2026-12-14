`ifndef _ADC_DRV
`define _ADC_DRV

`include "transaction_ADC.sv"

//-------------------------------------------------------------------------
// ADC_DRIVER
//  Converts adc_basic_tr into signal-level stimulus for the ADC (dut_if):
//    - v_ref, v_in (analog inputs, real)
//    - enable      (digital input)
//  Inputs are driven on the falling edge of the clock so they are stable
//  when the DUT samples them on the rising edge.
//-------------------------------------------------------------------------
class ADC_DRIVER extends uvm_driver #(adc_basic_tr);
  `uvm_component_utils(ADC_DRIVER)

  virtual dut_if #(NLEVELS) vif;

  // Clock cycles each transaction is held on the inputs.
  // With +ADC_DELAY the model needs nlevels extra cycles to convert,
  // so increase it from the test with uvm_config_db#(int)::set(..., "hold_cycles", N)
  int unsigned hold_cycles = 2;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //---------------------------------------
  // build phase
  //---------------------------------------
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual dut_if #(NLEVELS))::get(this, "", "vif", vif))
      `uvm_fatal("NO_VIF", {"virtual interface must be set for: ", get_full_name(), ".vif"})
    void'(uvm_config_db#(int unsigned)::get(this, "", "hold_cycles", hold_cycles));
    // With +ADC_DELAY the model starts a conversion every nlevels+1 cycles:
    // hold each value at least that long so every transaction gets converted
    if ($test$plusargs("ADC_DELAY") && hold_cycles < NLEVELS + 1)
      hold_cycles = NLEVELS + 1;
  endfunction : build_phase

  //---------------------------------------
  // run phase
  //---------------------------------------
  virtual task run_phase(uvm_phase phase);
    reset_inputs();
    forever begin
      seq_item_port.get_next_item(req);
      `uvm_info(get_type_name(),
                $sformatf("Driving: enable=%0b v_in=%0.3f V v_ref=%0.3f V",
                          req.enable, req.v_in, req.v_ref), UVM_MEDIUM)
      drive(req);
      seq_item_port.item_done();
    end
  endtask : run_phase

  //---------------------------------------
  // Default (idle) values on the inputs
  //---------------------------------------
  virtual task reset_inputs();
    vif.enable <= 1'b0;
    vif.v_in   =  0.0;
    vif.v_ref  =  5.0;
  endtask : reset_inputs

  //---------------------------------------
  // drive - transaction level to signal level
  //---------------------------------------
  virtual task drive(adc_basic_tr tr);
    @(negedge vif.clk);
    vif.v_ref  =  tr.v_ref;
    vif.v_in   =  tr.v_in;
    vif.enable <= tr.enable;

    // Hold the stimulus long enough for the DUT to convert it
    repeat (hold_cycles) @(posedge vif.clk);
  endtask : drive

endclass : ADC_DRIVER

`endif // _ADC_DRV
