# Práctica 4: tests y checkers del ADC

## Tests (uno por fichero, en `dv/testbench/tests/`)

| Test | vPlan | Estímulo | Checkers propios | Resultado esperado con el modelo actual |
| --- | --- | --- | --- | --- |
| `test_adc_sanity` | TC-00 | 0 V, Vref/2, Vref | `chk_sanity_cero`, `chk_sanity_mitad`, `chk_sanity_fondo` (directos) | FAILED: Vref/2 da 4 en vez de 128 (bug 1) |
| `test_adc_senoidal` | TC-01b | Senoidal 0..Vref (2 × 64 muestras) y senoidal 1,5 ± 1 V (4 × 16) | `chk_sen_comparadas` + scoreboard | FAILED (bug 1) |
| `test_adc_vref` | TC-09 | Vref = 5; 3,3; 2,5; 1 V: aleatorias + extremos | `chk_vref_mitad` (directo) + scoreboard | FAILED (bug 1) |
| `test_adc_delay` | TC-08 | Rampa + 100 aleatorias, **con +ADC_DELAY** | `chk_delay_periodo` (directo) + SVA de retardo + scoreboard | Periodo correcto; valores FAILED (bug 1) |
| `test_adc_enable` | TC-05, TC-07 | Habilitar, deshabilitar, rehabilitar; estrés de `enable` | `chk_en_dato`, `chk_dis_sin_dato`, `chk_dis_q_cero`, `chk_reen_dato` | Habilitación correcta; valores FAILED (bug 1) |
| `test_adc_reset` | TC-06 | Dos resets con conversiones en marcha | `chk_rst_salidas`, `chk_rst_recupera` | Sin retardo, reset correcto. **Con -a, FAILED: bug 6** |
| `test_fuera_rango` | TC-04 | Vin < 0 y Vin > Vref | Monitor (data_ready llega) | FAILED: Vin < 0 deja de convertir (bug 3) |
| `test_principal` | TC-01..03 | Rampa, bordes, aleatorio, disable | Scoreboard | FAILED (bugs 1 y 2) |

El modelo no tiene pines de alimentación ni de GND (`v_zero` es un parámetro interno), así que a nivel de bloque solo se puede variar la referencia.

## Checkers: dónde está cada uno

| Dónde | Label | Qué comprueba | vPlan |
| --- | --- | --- | --- |
| Interfaz (SVA) | `chk_reset_salidas` | Con `rst_n = 0`, `data_ready = 0` y `adc_q = 0` | CHK-04 |
| Interfaz (SVA) | `chk_dr_no_x` | `data_ready` nunca X/Z fuera de reset | CHK-05 |
| Interfaz (SVA) | `chk_q_valido` | `data_ready = 1` ⇒ `adc_q` sin X/Z | CHK-05 |
| Interfaz (SVA) | `chk_dis_sin_delay` | Sin retardo: `!enable` ⇒ `!data_ready` en el ciclo siguiente | CHK-02 |
| Interfaz (SVA) | `chk_dis_con_delay` | Con retardo: tras nlevels+1 ciclos sin `enable`, no hay `data_ready` | CHK-02 |
| Interfaz (SVA) | `chk_conv_continua` | Sin retardo: con `enable`, `data_ready` se mantiene | CHK-03 |
| Interfaz (SVA) | `chk_pulso_delay` | Con retardo: `data_ready` dura 1 ciclo | CHK-06 |
| Interfaz (SVA) | `chk_periodo_delay` | Con retardo: `data_ready` cada nlevels+1 ciclos | CHK-06 |
| Interfaz (cover) | `cov_dr_sube`, `cov_dis_tras_dato`, `cov_reset_activo`, `cov_periodo_delay` | Que los escenarios han ocurrido (evita aserciones vacías) | COV |
| Monitor | (sin label) | X/Z en `data_ready` y `adc_q`; `data_ready` sin `enable`; `data_ready` llega | CHK-02, 03, 05 |
| Scoreboard | (sin label) | Código = floor(Vin · 2^N / Vref), saturado; usa la Vref de cada conversión | CHK-01 |
| Tests (directos) | `chk_sanity_*`, `chk_vref_mitad`, `chk_delay_periodo`, `chk_en_dato`, `chk_dis_*`, `chk_reen_dato`, `chk_rst_*`, `chk_sen_comparadas` | Comprobaciones puntuales del escenario de cada test | según test |

Todos los checkers informan con `uvm_error`, también las SVA de la interfaz. Así cuentan en el resultado del test (`** TEST PASSED / FAILED **`).

## Cómo ejecutar

```
./compile.sh test_adc_sanity          # un test, sin retardo
./compile.sh -a test_adc_delay        # con +ADC_DELAY (test_adc_delay lo necesita)
./compile.sh -a test_adc_reset        # el reset con retardo encuentra el bug 6
./compile.sh -r                       # regresión sin retardo (test_adc_delay avisa y no hace nada)
./compile.sh -a -r                    # regresión con retardo
```

El PASS/FAIL que muestra `compile.sh` en la regresión es el código de salida del simulador. Los errores de UVM no lo cambian, así que hay que mirar `** TEST PASSED / FAILED **` en el log de cada test.

Para depurar las SVA: en SimVision aparecen como señales bajo `top.dut_if` (por ejemplo `chk_periodo_delay`). Se ve en qué ciclo empieza y falla cada evaluación.

## Posibles bugs del modelo (`adc_dms_model.sv`, no modificado)

Los bugs 1 a 5 ya estaban en `NOTAS_PRACTICA3.md`. El 6 es nuevo.

### Issue 1: el ADC solo genera los códigos 0..8 (delta = Vref / nlevels)
- **Descripción:** `assign delta = (v_ref - v_zero) / nlevels;` divide entre 8 (nlevels), no entre 2^8. Con Vref = 5 V el escalón es 0,625 V en lugar de 19,53 mV. El ejemplo RNM del tema de verificación analógica usa `nlevels = 2**n`.
- **Reproducir:** `./compile.sh test_adc_sanity`. Con Vin = 2,5 V, `adc_q = 4` en lugar de 128 (`chk_sanity_mitad`).
- **Label:** ADC · bug.

### Issue 2: redondeo en lugar de truncado
- **Descripción:** `V_conv <= v_in / delta` convierte real a entero redondeando. Un ADC ideal trunca (floor). Pendiente de confirmar con la especificación.
- **Reproducir:** `./compile.sh test_principal` (secuencia de bordes), una vez corregido el issue 1.

### Issue 3: con Vin < 0 el ADC deja de convertir
- **Descripción:** para `v_in < 0`, `V_conv <= 'X` y no vuelve a dar `data_ready` mientras dure. Un ADC ideal saturaría a 0.
- **Reproducir:** `./compile.sh test_fuera_rango` ("enable = 1 y sin data_ready…").

### Issue 6: con ADC_DELAY, el reset no se atiende durante una conversión
- **Descripción:** con `+ADC_DELAY`, el `always @(posedge clk, negedge rst_n)` queda bloqueado en `repeat(nlevels) @(posedge clk)`. Si `rst_n` baja durante esa espera, el reset no se atiende: al terminar la espera el modelo pone `data_ready = 1` y `adc_q` con el reset activo.
- **Reproducir:** `./compile.sh -a test_adc_reset` → `chk_reset_salidas` (interfaz) y `chk_rst_salidas` (test).
- **Label:** ADC · bug.

### Observaciones menores (4, 5 y 7)
- **4:** `v_in == 0` usa asignación bloqueante y el código sale un ciclo antes.
- **5:** al rehabilitar sin retardo, el primer `data_ready` devuelve el `V_conv` de antes de deshabilitar.
- **7:** sin retardo, `data_ready` hace `= 0` y `= 1` en el mismo instante en cada flanco: un pulso de anchura cero. Se nota si se espera `@(posedge data_ready)`.

Al abrir cada issue en GitHub, poned el enlace en la tarea del aula virtual.
