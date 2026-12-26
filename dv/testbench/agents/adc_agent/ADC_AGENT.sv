`ifndef _ADC_AGT
`define _ADC_AGT

`include "transaction_ADC.sv"
`include "ADC_DRIVER.sv"
`include "ADC_MONITOR.sv"

//-------------------------------------------------------------------------
// ADC_AGENT
//  - monitor: siempre
//  - driver + sequencer: sólo si el agente es activo (por defecto lo es)
//-------------------------------------------------------------------------
class ADC_AGENT extends uvm_agent;
  `uvm_component_utils(ADC_AGENT)

  ADC_DRIVER                    driver;
  ADC_MONITOR                   monitor;
  uvm_sequencer #(adc_basic_tr) m_sequencer; // especializamos la clase uvm_sequencer con el tipo de nuestra transaccion. 
                                            // el sequencer basicamente recibe las secuencias, decide el turno y las entrega al driver

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    monitor = ADC_MONITOR::type_id::create("adc_mon", this);
    if (get_is_active() == UVM_ACTIVE) begin
      driver      = ADC_DRIVER::type_id::create("adc_drv", this);
      m_sequencer = uvm_sequencer#(adc_basic_tr)::type_id::create("m_sequencer", this);
    end
  endfunction : build_phase

  function void connect_phase(uvm_phase phase);
    if (get_is_active() == UVM_ACTIVE)
      driver.seq_item_port.connect(m_sequencer.seq_item_export); 
    //──┬───   ──────┬──────       ─────┬─────   ───────┬───────
    //  │            │                  │               └─ su "enchufe hembra": SIRVE transacciones
    //  │            │                  └─ el sequencer del agente
    //  │            └─ su "enchufe macho": PIDE transacciones
    //  └─ el driver del agente
  endfunction : connect_phase

endclass : ADC_AGENT

`endif // _ADC_AGT
