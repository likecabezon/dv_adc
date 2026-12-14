# Práctica 3: testbench UVM del ADC (block-level)

## Estructura

```
dv/testbench/
  testbench.sv            top: reloj (2 ns), reset, interfaz, DUT (adc_dms_model), config_db, run_test
  adc_params_pkg.sv       NLEVELS (bits), VREF, VREF_UV: un solo sitio para los parámetros
  dut_if.sv               interfaz parametrizada (v_in, v_ref real; clk, enable, rst_n, data_ready, adc_q)
  environment.sv          agente ADC + scoreboard
  base_test.sv            base de los tests: env, vif, wait_unreset(), wait_cycles(), resultado final
  ADC_SCOREBOARD.sv       modelo de referencia (ADC ideal) y comparación
  agents/adc_agent/
    transaction_ADC.sv    adc_basic_tr (estímulo + observación)
    ADC_DRIVER.sv         aplica enable, v_in, v_ref en el flanco de bajada
    ADC_MONITOR.sv        observa data_ready/adc_q, comprueba el protocolo y envía transacciones
    ADC_AGENT.sv          driver + sequencer + monitor
    ADC_SEQ_EN.sv         secuencias: aleatoria, valor fijo, rampa, bordes, disable, fuera de rango
  tests/
    test_dummy.sv         test vacío
    TEST_Principal.sv     test_principal: rampa + bordes + aleatorio + disable
    test_fuera_rango.sv   v_in < 0 y v_in > Vref
```

## Compilar y simular

```
./compile.sh test_principal         # sin retardo de conversión
./compile.sh -a test_principal      # con +ADC_DELAY (opción -a añadida al script)
./compile.sh -r                     # regresión (regr.list)
simvision -64 waves.shm &
```

Cambios en `compile.sh`:
- `-incdir ./dv/testbench/agents/adc_agent/`
- `-top top`, porque en block-level `digital_top` no se instancia
- opción `-a` para `+ADC_DELAY`

## Modelo de referencia (scoreboard)

Según la especificación, es un ADC ideal de 8 bits con Vref = 5 V:

    LSB = Vref / 2^N = 19,53 mV
    código = floor(v_in / LSB), saturado a 0 y a 255

## Temporización del modelo (la tiene en cuenta el monitor)

- Sin `ADC_DELAY`, el código del flanco m corresponde a la v_in del flanco m-1. Solo se comparan las conversiones en las que v_in no cambió entre m-1 y m.
- Con `ADC_DELAY`, una conversión empieza en el flanco k, el resultado sale en k+nlevels y data_ready dura 1 ciclo. Hay una conversión cada nlevels+1 ciclos, y el driver mantiene cada valor ese tiempo.

## Posibles bugs encontrados en adc_dms_model.sv (DUT, no modificado)

1. `delta = (v_ref - v_zero) / nlevels`: divide entre 8 en lugar de 2^8. Solo genera los códigos 0..8 en lugar de 0..255. **test_principal falla por esto.**
2. `V_conv <= v_in / delta` redondea al entero más cercano (conversión real→entero) en lugar de truncar (floor).
3. Con v_in < 0, V_conv = X y deja de dar data_ready. Un ADC ideal saturaría a 0 (test_fuera_rango).
4. v_in == 0 usa asignación bloqueante (`V_conv = '0`) y las demás no bloqueante. Por eso el código sale un ciclo antes que para el resto de tensiones.
5. Al volver a habilitar el ADC, el primer ciclo con data_ready = 1 devuelve el último V_conv, de antes de deshabilitarlo.

Pendiente de abrir los Issues correspondientes en GitHub.
