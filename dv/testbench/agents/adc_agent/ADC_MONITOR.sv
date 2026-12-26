`ifndef _ADC_MON
`define _ADC_MON

`include "transaction_ADC.sv"

//-------------------------------------------------------------------------
// ADC_MONITOR
//  Observa los pines del ADC y envía una transacción por cada ciclo en que
//  data_ready = 1, con el código (adc_q) y la tensión v_in con la que se
//  hizo esa conversión.
//
//  Temporización del modelo (adc_dms_model):
//   - Sin +ADC_DELAY: el código que sale en el flanco m corresponde a la
//     v_in del flanco m-1 (V_conv se asigna con <=). Si v_in == 0 la
//     asignación es bloqueante y el código sale en el mismo flanco. Por
//     eso sólo se marca como "estable" (comparable) si v_in no cambió
//     entre m-1 y m.
//   - Con +ADC_DELAY: la conversión que empieza en el flanco k (muestrea
//     v_in en k) da su resultado en k+nlevels, con data_ready = 1 durante
//     un ciclo. Sólo importa v_in en k.
//
//  Muestreo sin carreras: el driver cambia v_in/enable en el flanco de
//  bajada, así que se leen en el flanco de subida. Las salidas del modelo
//  cambian en el flanco de subida, así que se leen en el de bajada.
//
//  Comprobaciones de protocolo de data_ready:
//   - nunca X/Z fuera de reset
//   - (sin retardo) data_ready = 0 si enable = 0
//   - con enable = 1 tiene que llegar data_ready en un tiempo máximo
//-------------------------------------------------------------------------
class ADC_MONITOR extends uvm_monitor;
  `uvm_component_utils(ADC_MONITOR)

  uvm_analysis_port #(adc_basic_tr) port;
  virtual dut_if #(NLEVELS) vif;

  bit          use_delay;       // +ADC_DELAY presente
  int unsigned lat;             // ciclos entre la muestra de v_in y la salida
  int unsigned max_sin_ready;   // ciclos máximos con enable = 1 y sin data_ready

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //---------------------------------------
  // build phase
  //---------------------------------------
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    port = new("port", this);
    if (!uvm_config_db#(virtual dut_if #(NLEVELS))::get(this, "", "vif", vif))
      `uvm_fatal("NO_VIF", {"virtual interface must be set for: ", get_full_name(), ".vif"})

    use_delay     = $test$plusargs("ADC_DELAY");
    lat           = use_delay ? NLEVELS : 1;
    max_sin_ready = lat + 3;
  endfunction : build_phase

  // run phase
  task run_phase(uvm_phase phase);
    fork
      monitorizar();
    join_none
  endtask : run_phase

  task monitorizar();
    real         vin_hist[$];      // v_in en los últimos flancos de subida (vin_hist[0] = el más reciente)
    real         vref_hist[$];     // v_ref en los últimos flancos de subida (igual que vin_hist)
    logic        en_pos;           // enable en el último flanco de subida
    int unsigned sin_ready = 0;    // ciclos seguidos con enable = 1 y sin data_ready
    adc_basic_tr tr;

    forever begin
      // 1) Flanco de subida: el modelo muestrea sus entradas
      @(posedge vif.clk);
      vin_hist.push_front(vif.v_in);
      if (vin_hist.size() > lat + 1) void'(vin_hist.pop_back());
      vref_hist.push_front(vif.v_ref);
      if (vref_hist.size() > lat + 1) void'(vref_hist.pop_back());
      en_pos   = vif.enable;

      // 2) Flanco de bajada: las salidas del modelo ya están actualizadas
      @(negedge vif.clk);
      if (vif.rst_n !== 1'b1) begin
        vin_hist.delete();
        vref_hist.delete();
        sin_ready = 0;
        continue;
      end

      // --- Checkers de protocolo ---
      if ($isunknown(vif.data_ready)) // si el data_ready vale X o Z, vale 1 y marcamos el error
        `uvm_error("ADC_MON", "data_ready con valor X/Z")

      if (!use_delay && en_pos === 1'b0 && vif.data_ready === 1'b1) // comparacion de 4 estados,
        `uvm_error("ADC_MON", "data_ready = 1 con enable = 0")

      if (en_pos === 1'b1 && vif.data_ready !== 1'b1) begin
        sin_ready++;
        if (sin_ready == max_sin_ready)
          `uvm_error("ADC_MON", $sformatf("enable = 1 y sin data_ready durante %0d ciclos (v_in = %0.6f V)",
                                          sin_ready, vin_hist[0]))
      end else begin
        sin_ready = 0;
      end

      // --- Transacción con el resultado de la conversión ---
      if (vif.data_ready === 1'b1 && vin_hist.size() > lat) begin   
        if ($isunknown(vif.adc_q))
          `uvm_error("ADC_MON", "adc_q con X/Z cuando data_ready = 1")
        tr = adc_basic_tr::type_id::create("tr");   // objeto nuevo en cada transacción
        tr.enable     = en_pos;
        tr.data_ready = vif.data_ready;
        tr.code       = vif.adc_q;
        tr.v_ref      = vref_hist[lat];             // la referencia que había al convertir
        tr.v_ref_uv   = int'(tr.v_ref * 1.0e6);
        tr.v_in       = vin_hist[lat];
        tr.v_in_uv    = int'(tr.v_in * 1.0e6);
        tr.estable    = use_delay ? 1'b1 : (vin_hist[0] == vin_hist[1] && vref_hist[0] == vref_hist[1]); // estable es la forma que tiene el monitor de decirle al scoreboard que la 
        // conversion se puede comparar. Si use_delay=1, comparara la salida con vin_hist[lat]. Para use_delay=0, cuando la tension cambie en un flanco,
        // el codigo que da el ADC no correspondera al Vin de ahora, sino al anterior (asignaciones no bloqueantes, salvo para 0).
        `uvm_info(get_type_name(), {"Observed: ", tr.convert2string()}, UVM_HIGH)
        port.write(tr); // publica la transacción por el analysis port. Llega al write() del scoreboard, que compara tr.code con el modelo de referencia
      end
    end
  endtask : monitorizar

endclass : ADC_MONITOR

`endif // _ADC_MON
