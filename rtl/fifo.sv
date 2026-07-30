// Code your design here
//-----------------------------------------------------------------------------
// File   : fifo.sv
// Author : Abhishek Chakraborty
// Date   : 2026-07-30
// Brief  :
//-----------------------------------------------------------------------------
`timescale 1ns/1ns
module fifo(
  input clock,
  input reset,
  input write,
  input [3:0] data_in,
  input [3:0] addr,
  input transfer,
  output full,
  output empty,
  output reg [3:0] data_out
  );

  reg [3:0] mem[16];

  reg [3:0] rd_count;
  reg [3:0] wr_count;

  typedef enum bit [1:0] {RESET,TRANSFER,READ,WRITE} state_e;
  //RESET -> TRANSFER -> WRITE / READ -> RESET -> TRANSFER -> WRITE / READ ->
  //...

  state_e state, nstate;

  always@(posedge clock) begin
    if(!reset) begin
      state <= RESET;
    end
    else begin
      nstate <= state;
    end
  end

  always@(*) begin
    case(state)
      RESET : begin
        if(!reset) begin
          state = RESET;
        end
        else if(transfer) begin
          state = TRANSFER;
        end
      end
      TRANSFER : begin
        if(write && transfer) begin
          state = WRITE;
        end
        else if(!write && transfer) begin
          state = READ;
        end
        else if(!transfer) begin
          state = RESET;
        end
      end
      WRITE : begin
        if(write && transfer) begin
          state = WRITE;
        end
        else if(!write && transfer) begin
          state = READ;
        end
        else if(!transfer) begin
          state = RESET;
        end
      end
      READ : begin
        if(!write && transfer) begin
          state = READ;
        end
        else if(!write && transfer) begin
          state = WRITE;
        end
        else if(!transfer) begin
          state = RESET;
        end
      end
    endcase
  end

  always@(posedge clock) begin
    case(state)
      RESET : begin
        rd_count <= 'd0;
        wr_count <= 'd0;
        for(int i = 0; i < 16; i++) begin
          mem[i] <= 'd0;
        end
        data_out <= 'd0;
      end
      TRANSFER : begin
        rd_count <= rd_count;
        wr_count <= wr_count;
        data_out <= 'd0;
      end
      WRITE : begin
        mem[addr] <= data_in;
        wr_count <= wr_count + 'd1;
        rd_count <= rd_count;
        data_out <= 'd0;
      end
      READ : begin
        data_out <= mem[addr];
        rd_count <= rd_count + 'd1;
        wr_count <= wr_count;
      end
    endcase
  end

  assign full = ((rd_count > 'd0)&& (wr_count == 'd15)) ? 1'b1 : 1'b0;
  assign empty = ((rd_count == 'd15)&& (wr_count == 'd0)) ? 1'b1 : 1'b0;

endmodule : fifo
