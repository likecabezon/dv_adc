`include "ADC_AGENT.sv"
`include "ADC_SCOREBOARD.sv"

//-------------------------------------------------------------------------
// environment
//  Block-level del ADC: agente del ADC + scoreboard.
//  (El agente I2C sólo hace falta en system-level; además usa señales
//  scl/sda que esta dut_if no tiene.)
//-------------------------------------------------------------------------
class environment extends uvm_env;
  `uvm_component_utils(environment)

  ADC_AGENT      adc_agt;
  ADC_SCOREBOARD adc_sb;

  virtual dut_if #(NLEVELS) dut_vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    adc_agt = ADC_AGENT::type_id::create("adc_agt", this);
    adc_sb  = ADC_SCOREBOARD::type_id::create("adc_sb", this);
    if (!uvm_config_db#(virtual dut_if #(NLEVELS))::get(this, "", "vif", dut_vif))
      `uvm_fatal("NO_VIF", "environment: interface 'vif' not found in config_db")
  endfunction

  function void connect_phase(uvm_phase phase);
    adc_agt.monitor.port.connect(adc_sb.imp);
  endfunction

endclass : environment
