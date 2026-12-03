`ifndef _DUT_IF
`define _DUT_IF  

interface dut_if #(parameter nlevels = 8);
  //Entradas analogicas
  real                v_in;
  real                v_ref;
  // Entradas digitales
  logic               clk;
  logic               enable;
  logic               rst_n;
  // Salidas digitales
  logic               data_ready;
  logic[nlevels-1:0]  adc_q;
  
endinterface

`endif // _DUT_IF
