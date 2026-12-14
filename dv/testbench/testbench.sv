import uvm_pkg::*;
`include "uvm_macros.svh"

`include "adc_params_pkg.sv"
import adc_params_pkg::*;

`include "dut_if.sv"
`include "adc_dms_model.sv"
`include "lib_test.sv"

//-------------------------------------------------------------------------
// top
//  Verificación a nivel de bloque (block-level) del ADC.
//  DUT: adc_dms_model, conectado al testbench a través de dut_if.
//-------------------------------------------------------------------------
module top;

  dut_if #(.nlevels(NLEVELS)) dut_if();

  //---------------------------------------
  // Reloj: periodo 2 ns (especificación)
  //---------------------------------------
  initial dut_if.clk = 1'b0;
  always #1ns dut_if.clk = ~dut_if.clk;

  //---------------------------------------
  // Reset activo a nivel bajo: 5 ciclos
  //---------------------------------------
  initial begin
    dut_if.rst_n = 1'b0;
    repeat (5) @(posedge dut_if.clk);
    dut_if.rst_n <= 1'b1;
  end

  //---------------------------------------
  // DUT
  //---------------------------------------
  adc_dms_model #(.nlevels(NLEVELS)) DUT (
    .clk       (dut_if.clk),
    .rst_n     (dut_if.rst_n),
    .v_in      (dut_if.v_in),
    .v_ref     (dut_if.v_ref),
    .enable    (dut_if.enable),
    .data_ready(dut_if.data_ready),
    .adc_q     (dut_if.adc_q)
  );

  //---------------------------------------
  // Formas de onda, interfaz a la database y arranque de UVM
  //---------------------------------------
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars;
    $shm_open("waves.shm");
    $shm_probe("ASM");

    uvm_config_db#(virtual dut_if #(NLEVELS))::set(null, "*", "vif", dut_if);
    run_test();   // el test se elige con +UVM_TESTNAME (compile.sh <test>)
  end

endmodule : top
