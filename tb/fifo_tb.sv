// Code your testbench here
// or browse Examples
//-----------------------------------------------------------------------------
// File   : fifo_tb.sv
// Author : Abhishek Chakraborty
// Date   : 2026-07-30
// Brief  :
//-----------------------------------------------------------------------------
`timescale 1ns/1ns
import uvm_pkg::*;
`include "uvm_macros.svh"

interface intf;

  logic clock;
  logic reset;
  logic write;
  logic [3:0] addr;
  logic [3:0] data_in;
  logic transfer;
  logic full;
  logic empty;
  logic [3:0] data_out;

endinterface : intf

class transaction extends uvm_sequence_item;
  `uvm_object_utils(transaction)

  rand bit write;
  rand bit [3:0] addr;
  rand bit [3:0] data_in;
  rand bit transfer;
  bit [3:0] data_out;
  bit empty;
  bit full;

  function new(string name = "transaction");
    super.new(name);
  endfunction : new


endclass : transaction

class write_sequence extends uvm_sequence#(transaction);
  `uvm_object_utils(write_sequence)

  transaction tr;

  function new(string name = "write_sequence");
    super.new(name);
  endfunction : new

  virtual task body();

    repeat(10) begin
      tr = transaction::type_id::create("tr");

      start_item(tr);
      if(!(tr.randomize()) with {tr.write == 1; tr.data_in inside {[5:10]};}
        ) begin 
        `uvm_error("WRITE_SEQ",$sformatf("[WRITE_SEQ] : time : %0t, Transaction Randomization Failed!",$time()))
        end
      finish_item(tr);
    end

  endtask : body

endclass : write_sequence


class read_sequence extends uvm_sequence#(transaction);
  `uvm_object_utils(read_sequence)

  transaction tr;

  function new(string name = "read_sequence");
    super.new(name);
  endfunction : new

  virtual task body();

    repeat(10) begin
      tr = transaction::type_id::create("tr");

      start_item(tr);
      if(!tr.randomize() with {
            write == 0;
          }
        )
        `uvm_error("READ_SEQ",$sformatf("[READ_SEQ] : time : %0t, Transaction Randomization Failed!",$time()))
      finish_item(tr);
    end

  endtask : body

endclass : read_sequence

class write_sequencer extends uvm_sequencer#(transaction);
  `uvm_component_utils(write_sequencer)

  function new(string name = "write_sequencer", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

endclass : write_sequencer

class read_sequencer extends uvm_sequencer#(transaction);
  `uvm_component_utils(read_sequencer)

  function new(string name = "read_sequencer", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

endclass : read_sequencer


class virtual_sequencer extends uvm_sequencer;
  `uvm_component_utils(virtual_sequencer)

  write_sequencer write_sequencer_h;
  read_sequencer read_sequencer_h;


  function new(string name = "virtual_sequencer",uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

endclass : virtual_sequencer

class virtual_sequence extends uvm_sequence;
  `uvm_object_utils(virtual_sequence)
  `uvm_declare_p_sequencer(virtual_sequencer)

  write_sequence write_sequence_h;
  read_sequence read_sequence_h;


  function new(string name = "virtual_sequence");
    super.new(name);
  endfunction : new

  virtual task body();
    write_sequence_h = write_sequence::type_id::create("write_sequence_h");
    read_sequence_h = read_sequence::type_id::create("read_sequence_h");
    //fork
      //begin
        write_sequence_h.start(p_sequencer.write_sequencer_h);
      //end
      //begin
      //  #1000;
      //  read_sequence_h.start(p_sequencer.read_sequencer_h);
      //end
    //join
  endtask : body


endclass : virtual_sequence

class driver extends uvm_driver#(transaction);
  `uvm_component_utils(driver)

  transaction tr;
  virtual intf vif;

  function new(string name = "driver", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    tr = transaction::type_id::create("tr");
    if(!uvm_config_db#(virtual intf)::get(this,"*","vif",vif))
      `uvm_error("BUILD_PHASE",$sformatf("[DRIVER] : time : %0t, Interface handle not received in Driver!",$time()))

  endfunction : build_phase

  virtual task reset_task();
    repeat(10)@(posedge vif.clock);
    `uvm_info("RESET_TASK",$sformatf("[DRIVER] : time : %0t, RESET Operation Started!",$time()), UVM_NONE)
    vif.reset <= 'd0;
    vif.write <= 'd0;
    vif.transfer <= 'd0;
    vif.addr  <= 'd0;
    vif.data_in <= 'd0;
    repeat(10)@(posedge vif.clock);
    vif.reset <= 'd1;
    `uvm_info("RESET_TASK",$sformatf("[DRIVER] : time : %0t, RESET Operation Finished!",$time()), UVM_NONE)
  endtask : reset_task

  virtual task main();
    if(vif.reset) begin
      vif.transfer <= 'd1;
      repeat(2)@(posedge vif.clock);
      vif.write <= tr.write;
      vif.addr  <= tr.addr;
      if(tr.write) vif.data_in <= tr.data_in;
      repeat(2)@(posedge vif.clock);
      `uvm_info("MAIN_TASK",$sformatf("[DRIVER] : time : %0t, Main Operation Completed, write : %0d, addr : %0d, data_in : %0d",$time(),tr.write,tr.addr,tr.data_in), UVM_NONE)
      vif.write    <= 'd0;
      vif.addr     <= 'd0;
      vif.data_in  <= 'd0;
      vif.transfer <= 'd0;
    end
  endtask : main


  virtual task run_phase(uvm_phase phase);
    reset_task();
    repeat(2)@(posedge vif.clock);
    forever begin
      seq_item_port.get_next_item(tr);
      main();
      seq_item_port.item_done();
    end
  endtask : run_phase

endclass : driver


//class monitor extends uvm_monitor;
//endclass : monitor

//class scoreboard extends uvm_scoreboard;
//endclass : scoreboard

class agent extends uvm_agent;
  `uvm_component_utils(agent)

  driver driver_h;

  function new(string name = "agent", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    driver_h = driver::type_id::create("driver_h",this);

  endfunction : build_phase

endclass : agent

class write_agent extends agent;
  `uvm_component_utils(write_agent)

  write_sequencer write_sequencer_h;


  function new(string name = "write_agent", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    write_sequencer_h = write_sequencer::type_id::create("write_sequencer_h",this);

  endfunction : build_phase

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    driver_h.seq_item_port.connect(write_sequencer_h.seq_item_export);

  endfunction : connect_phase

endclass : write_agent

class read_agent extends agent;
  `uvm_component_utils(read_agent)

  read_sequencer read_sequencer_h;


  function new(string name = "read_agent", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    read_sequencer_h = read_sequencer::type_id::create("read_sequencer_h",this);

  endfunction : build_phase

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    driver_h.seq_item_port.connect(read_sequencer_h.seq_item_export);

  endfunction : connect_phase

endclass : read_agent

class env extends uvm_env;
  `uvm_component_utils(env)

  write_agent write_agent_h;
  read_agent read_agent_h;
  virtual_sequencer virtual_sequencer_h;

  function new(string name = "env", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    write_agent_h = write_agent::type_id::create("write_agent_h",this);
    read_agent_h = read_agent::type_id::create("read_agent_h",this);
    virtual_sequencer_h = virtual_sequencer::type_id::create("virtual_sequencer_h",this);
  endfunction : build_phase

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    virtual_sequencer_h.write_sequencer_h = write_agent_h.write_sequencer_h;
    virtual_sequencer_h.read_sequencer_h  = read_agent_h.read_sequencer_h;

  endfunction : connect_phase

endclass : env

class test extends uvm_test;
  `uvm_component_utils(test)

  env env_h;

  virtual_sequence virtual_sequence_h;

  function new(string name = "test", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    env_h = env::type_id::create("env_h",this);
    virtual_sequence_h = virtual_sequence::type_id::create("virtual_sequence_h");

  endfunction : build_phase


  virtual task run_phase(uvm_phase phase);

    phase.raise_objection(this);

    virtual_sequence_h.start(env_h.virtual_sequencer_h);

    phase.drop_objection(this);

  endtask : run_phase

endclass : test


module tb;

intf vif();

initial begin
  vif.clock = 1'b0;
  vif.reset = 1'b1;
end

always #10 vif.clock = ~vif.clock;

fifo dut_1(
  .clock(vif.clock),
  .reset(vif.reset),
  .transfer(vif.transfer),
  .write(vif.write),
  .addr(vif.addr),
  .data_in(vif.data_in),
  .empty(vif.empty),
  .full(vif.full),
  .data_out(vif.data_out)
  );

initial begin
  uvm_config_db#(virtual intf)::set(null,"*","vif",vif);
  run_test("test");
end


endmodule : tb
