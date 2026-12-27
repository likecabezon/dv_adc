# vPlan del ADC → testbench

Cada item del vPlan, con el test, el checker o el covergroup que lo implementa.
Las SVA y los covergroups están en `dv/testbench/dut_if.sv`, y los tests en `dv/testbench/tests/`.
"Modo" indica con qué opción hay que lanzarlo: `-a` es con `+ADC_DELAY`. Un test lanzado en el modo que no le corresponde avisa con un `UVM_WARNING` y termina sin hacer nada.

| vPlan | Tipo | Item | Implementación | Modo |
|---|---|---|---|---|
| 1.1.1 | tc | Funcionalidad del reset | `test_adc_reset` | los dos |
| 1.1.2 | chk | Salidas a 0 | SVA `chk_reset_q` + `chk_rst_salidas` (en el test) | los dos |
| 1.1.3 | chk | Señalización de conversión a 0 | SVA `chk_reset_dr` | los dos |
| 1.1.4 | cov | Transiciones del reset | `cg_reset` (entra, sale, reset de 1 ciclo, reset largo) | los dos |
| 1.2.1 | tc | Test enable ADC | `test_adc_enable` | los dos |
| 1.2.2 | chk | Sin señal de conversión | SVA `chk_dis_sin_dr` + `chk_dis_sin_dato` (en el test) | los dos |
| 1.2.3 | cov | Estados y transiciones | `cg_enable` (subida, bajada, pulsos, enable × data_ready) | los dos |
| 2.1 | — | Linealidad de la función de transferencia | `test_adc_rampa`: `chk_rampa_monotona`, `chk_rampa_codigos`, scoreboard; cobertura `cg_codigos` (*ver nota 1*) | los dos |
| 2.2.1 | tc | Testeo de saturación | `test_adc_saturacion` (y `test_fuera_rango`) | los dos |
| 2.2.2 | chk | Saturación limpia | `chk_sat_alta`, `chk_sat_baja`, `chk_sat_recupera`, `chk_sat_recupera_baja` + SVA `chk_q_valido` | los dos |
| 3.1.1 | tc | Retraso mínimo | `test_adc_retraso_min` | sin `-a` |
| 3.1.2 | tc | Retraso máximo | `test_adc_retraso_max` (hereda de `retraso_min`) | `-a` |
| 3.1.3 | chk | Latencia de conversión programable | `chk_latencia`, `chk_latencia_valor` (en los dos tests de retraso) | — |
| 3.2.1 | tc | Test rampa | `test_adc_rampa` | los dos |
| 3.2.2 | tc | Test V random | `test_adc_random` | los dos |
| 3.2.3 | chk | Señalización en el siguiente ciclo tras la conversión | SVA `chk_dr_siguiente` | los dos |
| 3.2.4 | chk | Duración de la señalización | SVA `chk_pulso_delay` (con retardo: 1 ciclo) y `chk_conv_continua` (sin retardo: continua) | los dos |
| 3.3.1 | tc | Testeo de conversión continua | `test_adc_continua` | los dos |
| 3.3.2 | chk | Frecuencia según el retardo configurado | `chk_cont_frecuencia` (test), `chk_frecuencia_max` (`retraso_max`), SVA `chk_periodo_delay` | los dos |
| 3.3.3 | cov | Conversiones continuas aleatorias | `cg_continua` (tandas de 0, 1, 2-5, 6-20 y más de 20 conversiones, × modo) | los dos |
| 4.1.1 | tc | Aborto en mitad de la conversión | `test_adc_aborto` (enable cae en cada fase 0..NLEVELS) | `-a` |
| 4.1.2 | chk | Data Ready no activo | `chk_abort_sin_dr`, `chk_abort_recupera` + SVA `chk_dis_sin_dr` | `-a` |
| 4.1.3 | cov | Enable cayendo en todo el rango de delay | `cg_aborto` (un bin por fase) | `-a` |
| 4.2.1 | tc | Reseteo en mitad de conversión | `test_adc_reset_mitad` (reset en cada fase 0..NLEVELS) | `-a` |
| 4.2.2 | chk | Salida a 0 | `chk_rstm_salida` + SVA `chk_reset_q` | `-a` |
| 4.2.3 | chk | Enable a 0 (*ver nota 2*) | `chk_rstm_dr` + SVA `chk_reset_dr`; `chk_rstm_recupera` | `-a` |
| 4.2.4 | cov | Reset durante el rango de delay | `cg_reset_fase` (un bin por fase) | `-a` |

**Nota 1:** en la captura, el item 2.1 estaba plegado. He supuesto que contiene la rampa, el scoreboard y la cobertura de códigos. Si tiene otros hijos, hay que ajustarlo.

**Nota 2:** "Enable a 0" lo he interpretado como "la señal de conversión (`data_ready`) a 0": durante el reset y, al soltarlo, hasta que termine una conversión completa nueva. Si significa otra cosa, hay que cambiar ese checker.

## Glue logic de la interfaz

Para saber en qué punto de una conversión cae `enable` o el reset, la interfaz sigue la conversión desde fuera, en el flanco de bajada. `en_curso` indica que hay una conversión empezada y `fase` cuenta los ciclos que lleva: con retardo va de 0 a NLEVELS, y en NLEVELS sale `data_ready`. `n_conv` cuenta las conversiones seguidas. No forma parte del DUT: solo la usan `chk_dr_siguiente` y los covergroups `cg_aborto`, `cg_reset_fase` y `cg_continua`, que se muestrean con `sample()` desde ese `always`.

## Cambios en checkers que ya existían

- `chk_reset_salidas` se divide en `chk_reset_q` (1.1.2) y `chk_reset_dr` (1.1.3). Las dos ignoran el primer flanco de la simulación, porque en t = 0 las salidas aún pueden valer X.
- `chk_dis_sin_delay` y `chk_dis_con_delay` se sustituyen por `chk_dis_sin_dr`. El nuevo es más estricto: con retardo, si `enable` baja en mitad de una conversión, esta se aborta (4.1). El antiguo `chk_dis_con_delay` dejaba terminar la conversión empezada.

## Modelo ideal (`-i`) para validar el testbench

`dv/testbench/models/adc_dms_model_ideal.sv` define también el módulo `adc_dms_model`, pero sin los bugs. `testbench.sv` lo elige con `` `ifdef ADC_IDEAL ``, y `compile.sh -i` añade `+define+ADC_IDEAL`.

```bash
./compile.sh -i -r 2>&1 | tee regr_ideal.log        # todo TEST PASSED
./compile.sh -i -a -r 2>&1 | tee regr_ideal_a.log   # todo TEST PASSED
./compile.sh -r 2>&1 | tee regr.log                 # modelo original: salen los bugs
./compile.sh -a -r 2>&1 | tee regr_a.log
grep -E "^  -- |TEST PASSED|TEST FAILED" regr_ideal.log
```

En `compile.sh` también se ha corregido la errata `ommand_regr_ini`, que hacía que `-c -r` no midiera la cobertura en las simulaciones de la regresión.

## Qué debería fallar con el modelo original

He comprobado la temporización con un modelo ciclo a ciclo en Python (modelo, driver, monitor, scoreboard, glue logic, SVA y checks de los tests). Con el modelo ideal no da ningún error en ningún test ni modo. Con el original:

| Test | Falla | Bug |
|---|---|---|
| `rampa`, `random`, `continua`, `saturacion`... | scoreboard (`ADC_SB`), `chk_rampa_codigos` | 1 (delta = Vref/nlevels) |
| `saturacion` | `chk_sat_baja`, `chk_sat_recupera`: con Vin < 0 no hay dato | 3 |
| `retraso_min` | `chk_latencia` "tras reset" y "rehabilitar": el dato sale en 1 ciclo, con la muestra anterior | 5 |
| `retraso_max` (`-a`) | `chk_latencia` "tras reset" y "rehabilitar": sale el resto de la conversión anterior | 6 y 8 |
| `aborto` (`-a`) | `chk_abort_sin_dr`, SVA `chk_dis_sin_dr`: la conversión abortada da su `data_ready` igualmente | **8 (nuevo)** |
| `reset_mitad` (`-a`) | `chk_rstm_salida`, SVA `chk_reset_q`/`chk_reset_dr` | 6 |

### Issue 8: con ADC_DELAY, bajar enable no aborta la conversión
- **Descripción:** con `+ADC_DELAY`, el `always` queda bloqueado en `repeat(nlevels) @(posedge clk)` y no mira `enable`. Si `enable` baja en mitad de una conversión, al terminar la espera pone `adc_q` y `data_ready = 1` igualmente. Además, mientras dura la espera no atiende la nueva subida de `enable`, y la siguiente conversión sale antes de tiempo.
- **Reproducir:** `./compile.sh -a test_adc_aborto` → `chk_abort_sin_dr` y la SVA `chk_dis_sin_dr`.
- **Label:** ADC · bug.
