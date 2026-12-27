//-------------------------------------------------------------------------
// test_adc_continua                    vPlan: 3.3.1 / chk 3.3.2 / cov 3.3.3
//  "Testeo de conversión continua": con enable = 1 el ADC convierte sin
//  parar. Tandas de 1, 3, 10 y 30 tensiones aleatorias con enable = 1,
//  separadas por enable = 0.
//   - chk_cont_frecuencia (3.3.2): en las tandas largas se cuentan los
//     datos en una ventana de 8 periodos: tienen que salir 8 (un dato por
//     ciclo sin retardo; uno cada NLEVELS+1 ciclos con +ADC_DELAY).
//   - Un enable de un solo ciclo: ninguna conversión (bin "ninguna").
//   - Al final, 200 transacciones con enable aleatorio (70 % habilitado)
//     para tandas de longitud aleatoria.
//  La cobertura de la longitud de las tandas es cg_continua (interfaz).
//
//  ./compile.sh test_adc_continua       ./compile.sh -a test_adc_continua
//-------------------------------------------------------------------------
class test_adc_continua extends base_test;
  `uvm_component_utils(test_adc_continua)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // Espera al primer dato de la tanda y cuenta los de los 8 periodos siguientes
  task medir_frecuencia(int unsigned tanda);
    int unsigned ciclos, datos, ventana;
    ventana = 8 * periodo_esperado();
    medir_latencia(ciclos);
    if (ciclos == 0) begin
      `uvm_error(get_name(), $sformatf("chk_cont_frecuencia: tanda de %0d, no llega ningún dato", tanda))
      return;
    end
    contar_datos(ventana, datos);
    chk_cont_frecuencia: assert (datos == 8)
      else `uvm_error(get_name(), $sformatf("chk_cont_frecuencia: tanda de %0d, %0d datos en %0d ciclos, esperados 8",
                                            tanda, datos, ventana))
  endtask

  task run_phase(uvm_phase phase);
    adc_basic_seq_enable     tanda;
    adc_seq_disable          parar;
    adc_seq_enable_aleatorio estres;
    int unsigned             longitudes[4] = '{1, 3, 10, 30};

    phase.raise_objection(this);
    `uvm_info(get_name(), "  ** TEST CONVERSION CONTINUA ADC **", UVM_LOW)
    wait_unreset();
    tanda  = adc_basic_seq_enable::type_id::create("tanda");
    parar  = adc_seq_disable::type_id::create("parar");
    estres = adc_seq_enable_aleatorio::type_id::create("estres");
    parar.n_trans = 2;

    foreach (longitudes[i]) begin
      tanda.n_trans = longitudes[i];
      if (longitudes[i] >= 10)
        fork
          tanda.start(env.adc_agt.m_sequencer);
          medir_frecuencia(longitudes[i]);
        join
      else
        tanda.start(env.adc_agt.m_sequencer);
      parar.start(env.adc_agt.m_sequencer);
    end

    // Enable de un solo ciclo (desde el test): no da tiempo a ninguna conversión
    aplicar(1.0, 1);
    aplicar(1.0, 0);
    wait_cycles(NLEVELS + 2);

    estres.n_trans = 200;
    estres.start(env.adc_agt.m_sequencer);
    parar.start(env.adc_agt.m_sequencer);

    esperar_conversion();
    phase.drop_objection(this);
  endtask
endclass : test_adc_continua
