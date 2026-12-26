`ifndef _ADC_SEQ
`define _ADC_SEQ

`include "transaction_ADC.sv"

//-------------------------------------------------------------------------
// Secuencias del ADC
//  Ojo: dentro de `uvm_do_with los nombres se buscan primero en la
//  transacción. Por eso las variables de las secuencias tienen nombres
//  distintos a los campos de adc_basic_tr (enable, v_in_uv, v_in...).
//-------------------------------------------------------------------------

//-------------------------------------------------------------------------
// n_trans TENSIONES ALEATORIAS en [0, Vref] con el ADC habilitado
class adc_basic_seq_enable extends uvm_sequence #(adc_basic_tr);
  int unsigned n_trans = 1; // en SystemVerilog todo lo que se declara dentro de una clase es publico por defecto

  `uvm_object_utils(adc_basic_seq_enable)

  function new(string name = "adc_basic_seq_enable");
    super.new(name);
  endfunction

  virtual task body(); // virtual es importante para polimorfismo, que permite sobreescribir funciones de padre usando tb punteros de padre
    `uvm_info(get_type_name(), $sformatf("%0d random voltages", n_trans), UVM_LOW)
    repeat (n_trans) begin
      `uvm_do_with(req, { req.enable == 1'b1; }) // la macro ya se encarga de declarar req
    end
  endtask : body
endclass : adc_basic_seq_enable
//-------------------------------------------------------------------------


//-------------------------------------------------------------------------
// Una TENSION CONCRETA (en microvoltios)
class adc_seq_valor extends uvm_sequence #(adc_basic_tr);
  int valor_uv;
  int vref_uv = VREF_UV;     // referencia (5 V por defecto)

  `uvm_object_utils(adc_seq_valor)

  function new(string name = "adc_seq_valor");
    super.new(name);
  endfunction

  virtual task body();
    `uvm_do_with(req, { req.enable == 1'b1; req.v_in_uv == valor_uv; req.v_ref_uv == vref_uv; })
  endtask : body
endclass : adc_seq_valor
//-------------------------------------------------------------------------

//-------------------------------------------------------------------------
// RAMPA: el centro de cada escalón -> recorre todos los códigos 0..2^N-1
class adc_seq_rampa extends uvm_sequence #(adc_basic_tr);
  `uvm_object_utils(adc_seq_rampa)

  function new(string name = "adc_seq_rampa");
    super.new(name);
  endfunction

  virtual task body();
    int v_uv;
    `uvm_info(get_type_name(), "ramp through all codes", UVM_LOW)
    for (int k = 0; k < 2**NLEVELS; k++) begin
      v_uv = int'((k + 0.5) * VREF_UV / (2.0**NLEVELS));
      `uvm_do_with(req, { req.enable == 1'b1; req.v_in_uv == v_uv; })
    end
  endtask : body
endclass : adc_seq_rampa
//-------------------------------------------------------------------------


//-------------------------------------------------------------------------
// BORDES ESCALON: justo por debajo y justo por encima de cada umbral k*LSB
//  (por debajo -> código k-1; por encima -> código k). Detectamos errores de redondeo
class adc_seq_bordes extends uvm_sequence #(adc_basic_tr);
  `uvm_object_utils(adc_seq_bordes)

  function new(string name = "adc_seq_bordes");
    super.new(name);
  endfunction

  virtual task body();
    real umbral_uv;
    int  v_uv;
    `uvm_info(get_type_name(), "values around every threshold", UVM_LOW)
    for (int k = 1; k < 2**NLEVELS; k++) begin
      umbral_uv = k * real'(VREF_UV) / (2.0**NLEVELS);
      v_uv = int'($floor(umbral_uv)) - 1; 
      `uvm_do_with(req, { req.enable == 1'b1; req.v_in_uv == v_uv; })
      v_uv = int'($ceil(umbral_uv)) + 1;
      `uvm_do_with(req, { req.enable == 1'b1; req.v_in_uv == v_uv; })
    end
  endtask : body
endclass : adc_seq_bordes
//-------------------------------------------------------------------------


//-------------------------------------------------------------------------
// ADC ENABLE OFF: no debe haber data_ready
class adc_seq_disable extends uvm_sequence #(adc_basic_tr);
  int unsigned n_trans = 5;

  `uvm_object_utils(adc_seq_disable)

  function new(string name = "adc_seq_disable");
    super.new(name);
  endfunction

  virtual task body();
    `uvm_info(get_type_name(), "ADC disabled", UVM_LOW)
    repeat (n_trans) begin
      `uvm_do_with(req, { req.enable == 1'b0; })
    end
  endtask : body
endclass : adc_seq_disable
//-------------------------------------------------------------------------


//-------------------------------------------------------------------------
// FUERA DE RANGO: v_in < 0 y v_in > Vref. Cada valor se repite varias
// transacciones para que el monitor pueda ver si deja de llegar data_ready.
class adc_seq_fuera_rango extends uvm_sequence #(adc_basic_tr);
  int unsigned repeticiones = 4;

  `uvm_object_utils(adc_seq_fuera_rango)

  function new(string name = "adc_seq_fuera_rango");
    super.new(name);
  endfunction

  virtual task body();
    int valores_uv[4] = '{-1_000_000, -1, VREF_UV + 1, VREF_UV + 1_000_000}; // el apostrofe es importante para que haga un literal/lista y no una simple concatenacion
    int v_uv;
    `uvm_info(get_type_name(), "out-of-range voltages", UVM_LOW)
    foreach (valores_uv[i]) begin
      v_uv = valores_uv[i];
      repeat (repeticiones) begin
        `uvm_do_with(req, { req.enable == 1'b1; req.v_in_uv == v_uv; })
      end
    end
  endtask : body
endclass : adc_seq_fuera_rango
//-------------------------------------------------------------------------


//=========================================================================
//  Secuencias añadidas en la Práctica 4
//=========================================================================

//-------------------------------------------------------------------------
// SENOIDAL: forma de onda a la entrada del ADC
//   v(i) = offset + amplitud * sin(2*pi*i / muestras_por_periodo)
//   Por defecto recorre todo el rango: de 0 V a Vref.
class adc_seq_senoidal extends uvm_sequence #(adc_basic_tr);
  int unsigned muestras_por_periodo = 64;
  int unsigned periodos             = 2;
  int          offset_uv            = VREF_UV / 2;   // nivel medio
  int          amplitud_uv          = VREF_UV / 2;   // amplitud de pico

  `uvm_object_utils(adc_seq_senoidal)

  function new(string name = "adc_seq_senoidal");
    super.new(name);
  endfunction

  virtual task body();
    const real PI = 3.14159265358979;
    real fase;
    int  v_uv;
    `uvm_info(get_type_name(), $sformatf("sine: %0d periods x %0d samples, offset %0d uV, amplitude %0d uV",
                                         periodos, muestras_por_periodo, offset_uv, amplitud_uv), UVM_LOW)
    for (int i = 0; i < periodos * muestras_por_periodo; i++) begin
      fase = 2.0 * PI * i / muestras_por_periodo;
      v_uv = offset_uv + int'(amplitud_uv * $sin(fase));
      `uvm_do_with(req, { req.enable == 1'b1; req.v_in_uv == v_uv; })
    end
  endtask : body
endclass : adc_seq_senoidal
//-------------------------------------------------------------------------


//-------------------------------------------------------------------------
// REFERENCIA VARIABLE: tensiones aleatorias en [0, vref] con otra Vref,
// más los extremos 0, justo por debajo de vref y vref.
class adc_seq_vref extends uvm_sequence #(adc_basic_tr);
  int          vref_uv = VREF_UV;   // referencia a usar (en uV)
  int unsigned n_trans = 50;

  `uvm_object_utils(adc_seq_vref)

  function new(string name = "adc_seq_vref");
    super.new(name);
  endfunction

  virtual task body();
    `uvm_info(get_type_name(), $sformatf("Vref = %0.3f V, %0d random voltages", vref_uv / 1.0e6, n_trans), UVM_LOW)
    `uvm_do_with(req, { req.enable == 1'b1; req.v_ref_uv == vref_uv; req.v_in_uv == 0; })
    repeat (n_trans) begin
      `uvm_do_with(req, { req.enable == 1'b1; req.v_ref_uv == vref_uv; })   // v_in en [0, vref] por c_rango
    end
    `uvm_do_with(req, { req.enable == 1'b1; req.v_ref_uv == vref_uv; req.v_in_uv == vref_uv - 1; })
    `uvm_do_with(req, { req.enable == 1'b1; req.v_ref_uv == vref_uv; req.v_in_uv == vref_uv; })
  endtask : body
endclass : adc_seq_vref
//-------------------------------------------------------------------------


//-------------------------------------------------------------------------
// HABILITACIÓN ALEATORIA (estrés): enable cambia de una transacción a otra.
//  La transacción tiene "soft enable == 1": aquí se desactiva esa
//  constraint para que el dist pueda dar también enable = 0. Por eso se
//  usa el estilo largo (create / start_item / randomize / finish_item).
class adc_seq_enable_aleatorio extends uvm_sequence #(adc_basic_tr);
  int unsigned n_trans = 100;
  int unsigned peso_on = 70;        // % de transacciones con enable = 1

  `uvm_object_utils(adc_seq_enable_aleatorio)

  function new(string name = "adc_seq_enable_aleatorio");
    super.new(name);
  endfunction

  virtual task body();
    `uvm_info(get_type_name(), $sformatf("%0d transactions, enable = 1 in %0d %%", n_trans, peso_on), UVM_LOW)
    repeat (n_trans) begin
      req = adc_basic_tr::type_id::create("req");
      start_item(req);
      req.c_enable.constraint_mode(0);          // quita "soft enable == 1"
      if (!req.randomize() with { req.enable dist { 1 := peso_on, 0 := 100 - peso_on }; })
        `uvm_error(get_type_name(), "randomize() failed")
      finish_item(req);
    end
  endtask : body
endclass : adc_seq_enable_aleatorio

`endif // _ADC_SEQ
//-------------------------------------------------------------------------