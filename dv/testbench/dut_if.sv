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

  //=======================================================================
  // CHECKERS DE INTERFAZ (SVA) - Práctica 4
  //  Concurrentes: se evalúan en cada flanco de subida, con el valor que
  //  tenían las señales justo ANTES del flanco. Cada uno lleva un label
  //  para poder mapearlo al vPlan. Usan `uvm_error para que cuenten en el
  //  resultado del test (TEST PASSED / FAILED).
  //=======================================================================

  // Glue logic: ¿se simula con retardo de conversión? (mismo plusarg que el modelo)
  bit use_delay;
  initial use_delay = $test$plusargs("ADC_DELAY");

  // CHK-04 Reset: con rst_n = 0 las salidas no se mueven (están a 0).
  //  Sin disable iff: precisamente queremos evaluarla durante el reset.
  chk_reset_salidas: assert property (@(posedge clk)
      !rst_n |-> (data_ready === 1'b0 && adc_q === '0))
    else `uvm_error("DUT_IF", $sformatf("chk_reset_salidas: salidas activas en reset (data_ready=%b, adc_q=%0d)",
                                         data_ready, adc_q))

  // CHK-05 data_ready nunca X/Z fuera de reset
  chk_dr_no_x: assert property (@(posedge clk) disable iff (!rst_n)
      !$isunknown(data_ready))
    else `uvm_error("DUT_IF", "chk_dr_no_x: data_ready con X/Z")

  // CHK-05 Cuando data_ready = 1, adc_q es válido (sin X/Z)
  chk_q_valido: assert property (@(posedge clk) disable iff (!rst_n)
      data_ready |-> !$isunknown(adc_q))
    else `uvm_error("DUT_IF", "chk_q_valido: adc_q con X/Z y data_ready = 1")

  // CHK-02 Sin enable no hay conversión.
  //  Sin retardo: el ADC responde en el flanco siguiente.
  chk_dis_sin_delay: assert property (@(posedge clk) disable iff (!rst_n)
      (!use_delay && !enable) |=> !data_ready)
    else `uvm_error("DUT_IF", "chk_dis_sin_delay: data_ready = 1 con enable = 0")

  //  Con retardo: una conversión ya empezada puede terminar, pero como
  //  mucho nlevels ciclos después de bajar enable.
  chk_dis_con_delay: assert property (@(posedge clk) disable iff (!rst_n)
      (use_delay && !enable) [*(nlevels+1)] |=> !data_ready)
    else `uvm_error("DUT_IF", "chk_dis_con_delay: data_ready con enable = 0 desde hace más de nlevels ciclos")

  // CHK-03 Sin retardo: con enable = 1 la conversión es continua
  //  (si hay dato y sigue habilitado, en el ciclo siguiente sigue habiendo dato)
  chk_conv_continua: assert property (@(posedge clk) disable iff (!rst_n)
      (!use_delay && enable && data_ready) |=> data_ready)
    else `uvm_error("DUT_IF", "chk_conv_continua: se ha perdido data_ready con enable = 1")

  // CHK-06 Con retardo: data_ready es un pulso de 1 ciclo...
  chk_pulso_delay: assert property (@(posedge clk) disable iff (!rst_n)
      (use_delay && data_ready) |=> !data_ready)
    else `uvm_error("DUT_IF", "chk_pulso_delay: data_ready dura más de un ciclo con ADC_DELAY")

  // CHK-06 ...y llega cada nlevels+1 ciclos (nlevels ciclos convirtiendo)
  chk_periodo_delay: assert property (@(posedge clk) disable iff (!rst_n || !enable)
      (use_delay && $rose(data_ready)) |=> (!data_ready) [*nlevels] ##1 data_ready)
    else `uvm_error("DUT_IF", "chk_periodo_delay: data_ready no llega cada nlevels+1 ciclos")

  //-----------------------------------------------------------------------
  // COBERTURA de los escenarios (evita que una aserción pase "de vacío")
  //-----------------------------------------------------------------------
  cov_dr_sube:       cover property (@(posedge clk) disable iff (!rst_n) $rose(data_ready));
  cov_dis_tras_dato: cover property (@(posedge clk) disable iff (!rst_n) data_ready ##1 !enable);
  cov_reset_activo:  cover property (@(posedge clk) $fell(rst_n));
  cov_periodo_delay: cover property (@(posedge clk) disable iff (!rst_n || !enable)
      use_delay && $rose(data_ready) ##1 (!data_ready) [*nlevels] ##1 data_ready);

endinterface

`endif // _DUT_IF
