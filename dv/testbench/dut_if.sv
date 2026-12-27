`ifndef _DUT_IF
`define _DUT_IF

interface dut_if #(parameter NLEVELS = 8);
  //Entradas analogicas
  real                v_in;
  real                v_ref;
  // Entradas digitales
  logic               clk;
  logic               enable;
  logic               rst_n;
  // Salidas digitales
  logic               data_ready;
  logic[NLEVELS-1:0]  adc_q;

  //=======================================================================
  // CHECKERS DE INTERFAZ (SVA)
  //  Concurrentes: se evalúan en cada flanco de subida, con el valor que
  //  tenían las señales justo ANTES del flanco. Cada uno lleva un label
  //  y, en el comentario, el item del vPlan que cubre. Usan `uvm_error
  //  para que cuenten en el resultado del test (TEST PASSED / FAILED).
  //=======================================================================

  //-----------------------------------------------------------------------
  // GLUE LOGIC (no es parte del DUT: la usan los checkers y la cobertura)
  //-----------------------------------------------------------------------
  // ¿Se simula con retardo de conversión? (mismo plusarg que el modelo)
  bit use_delay;
  initial use_delay = $test$plusargs("ADC_DELAY");

  // Seguimiento de la conversión en curso, visto desde fuera del ADC.
  //  Se actualiza en el flanco de BAJADA: ahí las salidas del modelo ya son
  //  estables y enable/rst_n todavía tienen el valor con el que el modelo
  //  muestreó en el flanco de subida anterior (el driver y los tests los
  //  cambian con <= en el flanco de bajada).
  //   en_curso : hay una conversión empezada
  //   fase     : flancos de subida desde el inicio de esa conversión
  //              (con ADC_DELAY: 0 .. NLEVELS; data_ready sale en fase = NLEVELS)
  //   n_conv   : conversiones seguidas desde que se activó enable
  //  (el always que las actualiza está más abajo, detrás de los covergroups)
  bit          en_curso;
  int unsigned fase;
  int unsigned n_conv;
  logic        rst_ant, en_ant, dr_ant;   // valores en el flanco de bajada anterior


  //-----------------------------------------------------------------------
  // 1.1 Comportamiento del reset
  //  Sin disable iff: precisamente queremos evaluarlas durante el reset.
  //-----------------------------------------------------------------------
  // En el primer flanco las salidas todavía pueden valer X: el reset
  // empieza en t = 0 y el modelo lo atiende como muy tarde en ese flanco.
  bit arrancado;
  always @(posedge clk) arrancado <= 1'b1;

  // 1.1.2 Salidas a 0 (también 4.2.2)
  chk_reset_q: assert property (@(posedge clk)
      (!rst_n && arrancado) |-> adc_q === '0)
    else `uvm_error("DUT_IF", $sformatf("chk_reset_q: adc_q = %0d en reset", adc_q))

  // 1.1.3 Señalización de conversión a 0 (también 4.2.3)
  chk_reset_dr: assert property (@(posedge clk)
      (!rst_n && arrancado) |-> data_ready === 1'b0)
    else `uvm_error("DUT_IF", $sformatf("chk_reset_dr: data_ready = %b en reset", data_ready))

  //-----------------------------------------------------------------------
  // Señales sin X/Z
  //-----------------------------------------------------------------------
  chk_dr_no_x: assert property (@(posedge clk) disable iff (!rst_n)
      !$isunknown(data_ready))
    else `uvm_error("DUT_IF", "chk_dr_no_x: data_ready con X/Z")

  // 2.2.2 (parte): cuando hay dato, adc_q es válido, también al saturar
  chk_q_valido: assert property (@(posedge clk) disable iff (!rst_n)
      data_ready |-> !$isunknown(adc_q))
    else `uvm_error("DUT_IF", "chk_q_valido: adc_q con X/Z y data_ready = 1")

  //-----------------------------------------------------------------------
  // 1.2.2 Sin enable no hay señal de conversión (también 4.1.2)
  //  Si el ADC ve enable = 0 en un flanco, en el siguiente data_ready = 0,
  //  con y sin retardo: una conversión a medias se aborta.
  //-----------------------------------------------------------------------
  chk_dis_sin_dr: assert property (@(posedge clk) disable iff (!rst_n)
      !enable |=> !data_ready)
    else `uvm_error("DUT_IF", "chk_dis_sin_dr: data_ready = 1 con enable = 0")

  //-----------------------------------------------------------------------
  // 3.2 Señalización de conversión finalizada
  //-----------------------------------------------------------------------
  // 3.2.3 data_ready llega en el ciclo siguiente al último de la conversión.
  //  Sin retardo: la conversión dura 1 ciclo (enable en este flanco y en el
  //  anterior -> dato en el siguiente).
  //  Con retardo: dura NLEVELS ciclos (fase = NLEVELS-1 -> dato en el siguiente).
  chk_dr_siguiente: assert property (@(posedge clk) disable iff (!rst_n)
      (enable && $past(rst_n) &&
       (use_delay ? (en_curso && fase == NLEVELS - 1) : $past(enable)))
      |=> data_ready)
    else `uvm_error("DUT_IF", "chk_dr_siguiente: la conversión ha terminado y data_ready no llega en el ciclo siguiente")

  // 3.2.4 Duración de la señalización
  //  Sin retardo: con enable = 1 data_ready se mantiene (conversión continua)
  chk_conv_continua: assert property (@(posedge clk) disable iff (!rst_n)
      (!use_delay && enable && data_ready) |=> data_ready)
    else `uvm_error("DUT_IF", "chk_conv_continua: se ha perdido data_ready con enable = 1")

  //  Con retardo: data_ready es un pulso de 1 ciclo
  chk_pulso_delay: assert property (@(posedge clk) disable iff (!rst_n)
      (use_delay && data_ready) |=> !data_ready)
    else `uvm_error("DUT_IF", "chk_pulso_delay: data_ready dura más de un ciclo con ADC_DELAY")

  // 3.3.2 Frecuencia según el retardo: con retardo, un dato cada NLEVELS+1 ciclos
  chk_periodo_delay: assert property (@(posedge clk) disable iff (!rst_n || !enable)
      (use_delay && $rose(data_ready)) |=> (!data_ready) [*NLEVELS] ##1 data_ready)
    else `uvm_error("DUT_IF", "chk_periodo_delay: data_ready no llega cada NLEVELS+1 ciclos")

  //=======================================================================
  // COBERTURA FUNCIONAL
  //=======================================================================

  // 1.1.4 Transiciones del reset
  covergroup cg_reset @(posedge clk);
    option.per_instance = 1;
    cp_rst: coverpoint rst_n {
      bins entra = (1 => 0);
      bins sale  = (0 => 1);
      bins corto = (1 => 0 => 1);           // reset de 1 ciclo
      bins largo = (1 => 0 [*3:50] => 1);   // reset de 3 o más ciclos
    }
    cp_modo: coverpoint use_delay { bins sin_retardo = {0}; bins con_retardo = {1}; }
  endgroup

  // 1.2.3 Estados y transiciones del enable (muestreo en la bajada:
  //  enable = valor que vio el ADC, data_ready = lo que respondió)
  covergroup cg_enable @(negedge clk iff (rst_n === 1'b1));
    option.per_instance = 1;
    cp_en_trans: coverpoint enable {
      bins sube      = (0 => 1);
      bins baja      = (1 => 0);
      bins pulso_off = (1 => 0 => 1);        // deshabilitado 1 ciclo
      bins pulso_on  = (0 => 1 => 0);        // habilitado 1 ciclo
      bins largo_off = (0 [*5:100]);
    }
    cp_en: coverpoint enable     { bins off = {0}; bins on = {1}; }
    cp_dr: coverpoint data_ready { bins sin_dato = {0}; bins dato = {1}; }
    x_estado: cross cp_en, cp_dr {
      // Deshabilitado y con dato no debe ocurrir: lo vigila chk_dis_sin_dr
      ignore_bins dis_con_dato = binsof(cp_en.off) && binsof(cp_dr.dato);
    }
    cp_modo: coverpoint use_delay { bins sin_retardo = {0}; bins con_retardo = {1}; }
  endgroup

  // 2.1 Códigos de salida (linealidad: todos los códigos aparecen)
  covergroup cg_codigos with function sample(logic [NLEVELS-1:0] q);
    option.per_instance = 1;
    cp_q: coverpoint q {
      bins cero      = {0};
      bins fondo     = {(1 << NLEVELS) - 1};
      bins codigo[]  = {[1 : (1 << NLEVELS) - 2]};
    }
  endgroup

  // 3.3.3 Conversiones continuas: cuántas seguidas antes de bajar enable o de un reset
  covergroup cg_continua with function sample(int unsigned n);
    option.per_instance = 1;
    cp_n: coverpoint n {
      bins ninguna = {0};          // se deshabilitó antes de acabar la primera
      bins una     = {1};
      bins pocas   = {[2:5]};
      bins varias  = {[6:20]};
      bins muchas  = {[21:$]};
    }
    cp_modo: coverpoint use_delay { bins sin_retardo = {0}; bins con_retardo = {1}; }
    x_n_modo: cross cp_n, cp_modo;
  endgroup

  // 4.1.3 Enable cayendo en todo el rango del retardo
  covergroup cg_aborto with function sample(bit conv, int unsigned f);
    option.per_instance = 1;
    cp_fase: coverpoint f iff (use_delay && conv) {
      bins fase[]     = {[0 : NLEVELS - 1]};  // en mitad de la conversión
      bins tras_dato  = {NLEVELS};            // justo después de salir el dato
    }
  endgroup

  // 4.2.4 Reset durante todo el rango del retardo
  covergroup cg_reset_fase with function sample(bit conv, int unsigned f);
    option.per_instance = 1;
    cp_conv: coverpoint conv { bins parado = {0}; bins convirtiendo = {1}; }
    cp_fase: coverpoint f iff (use_delay && conv) {
      bins fase[]     = {[0 : NLEVELS - 1]};
      bins tras_dato  = {NLEVELS};
    }
  endgroup

  cg_reset      cg_reset_i      = new();
  cg_enable     cg_enable_i     = new();
  cg_codigos    cg_codigos_i    = new();
  cg_continua   cg_continua_i   = new();
  cg_aborto     cg_aborto_i     = new();
  cg_reset_fase cg_reset_fase_i = new();

  // Actualización de la glue logic y muestreo de los covergroups con sample()
  //  (va detrás de los covergroups porque los usa)
  always @(negedge clk) begin
    if (rst_n !== 1'b1) begin
      // Entrada en reset: ¿en qué punto de la conversión llegó? (4.2.4)
      if (rst_ant === 1'b1) begin
        cg_reset_fase_i.sample(en_curso, fase);
        if (en_ant === 1'b1) cg_continua_i.sample(n_conv);
      end
      en_curso <= 1'b0;
      fase     <= 0;
      n_conv   <= 0;
    end else if (enable !== 1'b1) begin
      // Bajada de enable: ¿en qué punto de la conversión? (4.1.3)
      if (en_ant === 1'b1) begin
        cg_aborto_i.sample(en_curso, fase);
        cg_continua_i.sample(n_conv);
      end
      en_curso <= 1'b0;
      fase     <= 0;
      n_conv   <= 0;
    end else begin
      // Habilitado: empieza una conversión si no había ninguna o si en el
      // ciclo anterior salió el resultado de la anterior
      if (!en_curso || dr_ant === 1'b1) begin
        en_curso <= 1'b1;
        fase     <= 0;
      end else begin
        fase     <= fase + 1;
      end
      if (data_ready === 1'b1) begin
        n_conv <= n_conv + 1;
        if (!$isunknown(adc_q)) cg_codigos_i.sample(adc_q);
      end
    end
    rst_ant <= rst_n;
    en_ant  <= enable;
    dr_ant  <= data_ready;
  end

  //-----------------------------------------------------------------------
  // COBERTURA de los escenarios (evita que una aserción pase "de vacío")
  //-----------------------------------------------------------------------
  cov_dr_sube:       cover property (@(posedge clk) disable iff (!rst_n) $rose(data_ready));
  cov_dis_tras_dato: cover property (@(posedge clk) disable iff (!rst_n) data_ready ##1 !enable);
  cov_reset_activo:  cover property (@(posedge clk) $fell(rst_n));
  cov_periodo_delay: cover property (@(posedge clk) disable iff (!rst_n || !enable)
      use_delay && $rose(data_ready) ##1 (!data_ready) [*NLEVELS] ##1 data_ready);

endinterface

`endif // _DUT_IF
