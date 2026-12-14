`include "environment.sv"

//-------------------------------------------------------------------------
// base_test: de aquí heredan todos los tests
//-------------------------------------------------------------------------
class base_test extends uvm_test;

  environment env;
  virtual dut_if #(NLEVELS) vif;

  `uvm_component_utils(base_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = environment::type_id::create("env", this);
    if (!uvm_config_db#(virtual dut_if #(NLEVELS))::get(this, "", "vif", vif))
      `uvm_fatal("NO_VIF", "base_test: interface 'vif' not found in config_db")
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    uvm_top.print_topology();
  endfunction

  // Espera a que se libere el reset (rst_n = 1)
  task wait_unreset();
    wait (vif.rst_n === 1'b1);
    @(posedge vif.clk);
  endtask

  // Espera n ciclos de reloj
  task wait_cycles(int unsigned n);
    repeat (n) @(posedge vif.clk);
  endtask

  // Resultado final del test
  function void report_phase(uvm_phase phase);
    uvm_report_server srv;
    int unsigned      n_err;
    srv   = uvm_report_server::get_server();
    n_err = srv.get_severity_count(UVM_ERROR) + srv.get_severity_count(UVM_FATAL);
    if (n_err == 0)
      `uvm_info("RESULT", "** TEST PASSED **", UVM_NONE)
    else
      `uvm_info("RESULT", $sformatf("** TEST FAILED: %0d errors **", n_err), UVM_NONE)
  endfunction

endclass : base_test
