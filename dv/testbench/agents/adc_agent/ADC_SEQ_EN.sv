`ifndef _ADC_SEQ
`define _ADC_SEQ

`include "transaction_ADC.sv"

//-------------------------------------------------------------------------
// Secuencias del ADC
//  Ojo: dentro de `uvm_do_with los nombres se buscan primero en la
//  transacción. Por eso las variables de las secuencias tienen nombres
//  distintos a los campos de adc_basic_tr (enable, v_in_uv, v_in...).
//-------------------------------------------------------------------------

// n_trans tensiones aleatorias en [0, Vref] con el ADC habilitado
class adc_basic_seq_enable extends uvm_sequence #(adc_basic_tr);
  int unsigned n_trans = 1;

  `uvm_object_utils(adc_basic_seq_enable)

  function new(string name = "adc_basic_seq_enable");
    super.new(name);
  endfunction

  virtual task body();
    `uvm_info(get_type_name(), $sformatf("%0d random voltages", n_trans), UVM_LOW)
    repeat (n_trans) begin
      `uvm_do_with(req, { req.enable == 1'b1; })
    end
  endtask : body
endclass : adc_basic_seq_enable


// Una tensión concreta (en microvoltios)
class adc_seq_valor extends uvm_sequence #(adc_basic_tr);
  int valor_uv;

  `uvm_object_utils(adc_seq_valor)

  function new(string name = "adc_seq_valor");
    super.new(name);
  endfunction

  virtual task body();
    `uvm_do_with(req, { req.enable == 1'b1; req.v_in_uv == valor_uv; })
  endtask : body
endclass : adc_seq_valor


// Rampa: el centro de cada escalón -> recorre todos los códigos 0..2^N-1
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


// Bordes: justo por debajo y justo por encima de cada umbral k*LSB
//  (por debajo -> código k-1; por encima -> código k)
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


// ADC deshabilitado: no debe haber data_ready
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


// Fuera de rango: v_in < 0 y v_in > Vref. Cada valor se repite varias
// transacciones para que el monitor pueda ver si deja de llegar data_ready.
class adc_seq_fuera_rango extends uvm_sequence #(adc_basic_tr);
  int unsigned repeticiones = 4;

  `uvm_object_utils(adc_seq_fuera_rango)

  function new(string name = "adc_seq_fuera_rango");
    super.new(name);
  endfunction

  virtual task body();
    int valores_uv[4] = '{-1_000_000, -1, VREF_UV + 1, VREF_UV + 1_000_000};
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

`endif // _ADC_SEQ
