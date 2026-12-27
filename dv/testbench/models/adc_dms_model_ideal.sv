// Modelo IDEAL del ADC, para validar el testbench (./compile.sh -i ...).
// Misma interfaz y misma temporización que adc_dms_model, sin sus bugs.
// Con este modelo todos los tests deberían dar TEST PASSED, con y sin -a.
module adc_dms_model #(parameter nlevels = 8)(
  input  logic              clk,
  input  logic              rst_n,
  input  real               v_in,
  input  real               v_ref,
  input  logic              enable,
  output logic              data_ready,
  output logic[nlevels-1:0] adc_q
);
  parameter real v_zero = 0;
  localparam int unsigned CODE_MAX = (1 << nlevels) - 1;

  bit                 use_delay = 0;
  logic [nlevels-1:0] V_conv;       // muestra convertida
  logic               conv_valida;  // hay una muestra válida en V_conv
  int unsigned        cuenta;       // ciclos que faltan (modo con retardo)

  initial use_delay = $test$plusargs("ADC_DELAY");

  // Bug 1: el escalón es Vref / 2^N, no Vref / N
  // Bug 2: trunca (floor), no redondea
  // Bug 3: Vin < 0 satura a 0, no da X
  function automatic logic [nlevels-1:0] convertir(real vin, real vref);
    real x;
    if (vref <= v_zero || vin <= v_zero) return '0;
    x = (vin - v_zero) / ((vref - v_zero) / real'(1 << nlevels));
    if (x >= CODE_MAX) return '1;
    return int'($floor(x));
  endfunction

  // Todo con asignaciones no bloqueantes (bugs 4 y 7).
  // Sin "repeat": un contador, para que el reset y el enable se atiendan
  // en cualquier ciclo (bug 6, y aborto de la conversión al bajar enable).
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      adc_q       <= '0;
      data_ready  <= 1'b0;
      conv_valida <= 1'b0;
      cuenta      <= 0;
    end else if (!enable) begin
      adc_q       <= '0;
      data_ready  <= 1'b0;
      conv_valida <= 1'b0;          // bug 5: al rehabilitar no sale la muestra vieja
      cuenta      <= 0;
    end else if (!use_delay) begin
      // Sin retardo: muestrea en un flanco y la saca en el siguiente
      V_conv      <= convertir(v_in, v_ref);
      conv_valida <= 1'b1;
      if (conv_valida) begin
        adc_q      <= V_conv;
        data_ready <= 1'b1;
      end
    end else begin
      // Con retardo: muestrea, convierte nlevels ciclos y da un pulso de 1 ciclo.
      // Periodo = nlevels + 1, como el original.
      if (cuenta == 0) begin
        V_conv     <= convertir(v_in, v_ref);
        data_ready <= 1'b0;
        cuenta     <= nlevels;
      end else if (cuenta == 1) begin
        adc_q      <= V_conv;
        data_ready <= 1'b1;
        cuenta     <= 0;
      end else begin
        data_ready <= 1'b0;
        cuenta     <= cuenta - 1;
      end
    end
  end
endmodule : adc_dms_model
