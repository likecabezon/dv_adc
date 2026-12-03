import uvm_pkg::*;
`include "uvm_macros.svh"

`include "dut_if.sv"
`include "lib_test.sv"
`include "adc_dms_model.sv"

module top;
  dut_if dut_if();
  
  //instantiate digital_top? (for system-level only)
  bit reset_n;
  bit clk;
  //instantiate adc
  adc_dms_model DUT #(parameter nlevels = 8)(
  .clk(clk),
  .rst_n(reset_n),
  .v_in(dut_if.v_in),
  .v_ref(dut_if.v_ref),
  .enable(dut_if.enable),
  
  .data_ready(dut_if.data_ready),
  .adc_q(dut_if.adc_q)
);
  
  initial begin
    $dumpfile("dump.vcd"); $dumpvars;
    $shm_open("waves.shm");
    $shm_probe("ASM");
    //reset?
  end
  
  //clock?
  
  initial begin
    //interface to database
      //---------------------------------------
  //passing the interface handle to lower heirarchy using set method 
  //and enabling the wave dump
  //---------------------------------------
  initial begin 
    uvm_config_db#(virtual dut_if)::set(uvm_root::get(),"*","vif",dut_if);
    //enable wave dump
    $dumpfile("dump.vcd"); 
    $dumpvars;
  end
    run_test(); //+UVM_TESTNAME=test_i2c_write
  end
    
endmodule : top
