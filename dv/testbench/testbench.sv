import uvm_pkg::*;
`include "uvm_macros.svh"

`include "dut_if.sv"
`include "lib_test.sv"
`include "adc_dms_model.sv"

module top;
  dut_if dut_if();
  
  //instantiate digital_top? (for system-level only)
  
  //instantiate adc
  i2c_slave dut(.SDA(dut_if.sdata), .SCL(dut_if.sclk), .rst_n(dut_if.reset_n),
            .address(7'h01),
            .reg_addr(), .reg_wr_data(), .wr1rd0(), .reg_rd_data(), .reg_req());
  
  initial begin
    $dumpfile("dump.vcd"); $dumpvars;
    $shm_open("waves.shm");
    $shm_probe("ASM");
    //reset?
  end
  
  //clock?
  
  initial begin
    //interface to database
    run_test(); //+UVM_TESTNAME=test_i2c_write
  end
    
endmodule : top
