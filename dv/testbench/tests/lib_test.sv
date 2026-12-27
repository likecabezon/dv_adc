`include "base_test.sv"

`include "ADC_SEQ_EN.sv"

`include "test_dummy.sv"
`include "TEST_Principal.sv"
`include "test_fuera_rango.sv"

// Práctica 4
`include "test_adc_sanity.sv"
`include "test_adc_senoidal.sv"
`include "test_adc_vref.sv"
`include "test_adc_delay.sv"
`include "test_adc_enable.sv"
`include "test_adc_reset.sv"

// vPlan (tests nuevos)
`include "test_adc_saturacion.sv"
`include "test_adc_retraso_min.sv"
`include "test_adc_retraso_max.sv"   // hereda de test_adc_retraso_min
`include "test_adc_rampa.sv"
`include "test_adc_random.sv"
`include "test_adc_continua.sv"
`include "test_adc_aborto.sv"
`include "test_adc_reset_mitad.sv"   // hereda de test_adc_aborto
