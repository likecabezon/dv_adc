`ifndef _ADC_PARAMS_PKG
`define _ADC_PARAMS_PKG

//-------------------------------------------------------------------------
// adc_params_pkg
//  Parámetros del ADC definidos en UN solo sitio. Los usan el top
//  (interfaz y modelo), la transacción, el monitor, las secuencias y el
//  scoreboard. Para probar otra resolución basta con cambiar NLEVELS aquí.
//-------------------------------------------------------------------------
package adc_params_pkg;
  parameter int  NLEVELS = 8;           // bits de salida del ADC (parámetro nlevels del modelo)
  parameter real VREF    = 5.0;         // tensión de referencia en V (fija según la especificación)
  parameter int  VREF_UV = 5_000_000;   // la misma tensión en microvoltios (para las constraints)
endpackage

`endif // _ADC_PARAMS_PKG
