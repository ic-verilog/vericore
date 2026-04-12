// SPDX-License-Identifier: Apache-2.0
// Copyright 2019 Western Digital Corporation or its affiliates.
// 
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
// 
// http://www.apache.org/licenses/LICENSE-2.0
// 
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

`include "verim_riscv_defines.v"

module dbg (
   input logic                         clk,
   input logic                         rst_n,

   // outputs to the core for command and data interface
   output logic [31:0]                 dbg_cmd_addr,
   output logic [31:0]                 dbg_cmd_wrdata,
   output logic                        dbg_cmd_valid,
   output logic                        dbg_cmd_write, // 1: write command, 0: read_command
   output logic [1:0]                  dbg_cmd_type,  // 0:gpr 1:csr 2: memory 
   output logic [1:0]                  dbg_cmd_size,  // size of the abstract mem access debug command
   output logic                        dbg_core_rst_l, // core reset from dm

   // inputs back from the core/dec
   input  logic [31:0]                 core_dbg_rddata,
   input  logic                         core_dbg_cmd_done, // This will be treated like a valid signal
   input  logic                         core_dbg_cmd_fail, // Exception during command run

   // Signals to dma to get a bubble
   output logic                        dbg_dma_bubble,   // Debug needs a bubble to send a valid
   input  logic                        dma_dbg_ready,    // DMA is ready to accept debug request

   // interface with the rest of the core to halt/resume handshaking
   output logic                        dbg_halt_req,   // This is a pulse
   output logic                        dbg_resume_req, // Debug sends a resume requests. Pulse
   input  logic                        dec_tlu_debug_mode, // Core is in debug mode
   input  logic                        dec_tlu_dbg_halted, // Core is halted now

   // DMI interface (from rvjtag_tap)
   input  logic [6:0]                  dmi_reg_addr,
   input  logic [31:0]                 dmi_reg_wdata,
   input  logic                        dmi_reg_en,
   input  logic                        dmi_reg_wr_en,
   output logic [31:0]                 dmi_reg_rdata,
   output logic [1:0]                  dmi_reg_status
);

   // Debug Module Registers (Simplified RISC-V Debug Spec 0.13.2)
   // 0x10: dmcontrol
   // 0x11: dmstatus
   // 0x16: abstractcs
   // 0x17: command
   // 0x04: data0
   
   logic [31:0] dmcontrol;
   logic [31:0] dmstatus;
   logic [31:0] abstractcs;
   logic [31:0] command;
   logic [31:0] data0;

   // dmcontrol bits
   logic haltreq;
   logic resumereq;
   logic hartreset;
   logic dmactive;

   assign haltreq   = dmcontrol[31];
   assign resumereq = dmcontrol[30];
   assign hartreset = dmcontrol[1];
   assign dmactive  = dmcontrol[0];

   assign dbg_halt_req   = haltreq;
   assign dbg_resume_req = resumereq;
   assign dbg_core_rst_l = !hartreset;
   assign dbg_dma_bubble = dbg_cmd_valid; // Simplified

   // dmstatus bits
   assign dmstatus = {
      14'b0,
      1'b0, // impext
      1'b0, // reserved
      1'b0, // allhavereset
      1'b0, // anyhavereset
      1'b1, // allresumeack
      1'b1, // anyresumeack
      1'b0, // allnonexistent
      1'b0, // anynonexistent
      1'b0, // allunavail
      1'b0, // anyunavail
      dec_tlu_dbg_halted, // allhalted
      dec_tlu_dbg_halted, // anyhalted
      !dec_tlu_dbg_halted, // allrunning
      !dec_tlu_dbg_halted, // anyrunning
      4'h2  // version (0.13)
   };

   // abstractcs bits
   // [12:8]: datacount (number of data registers implemented)
   // [3:0]: cmderr (0: no error, 1: busy, 2: not supported, 3: exception, 4: wrong state)
   logic [2:0] cmderr;
   assign abstractcs = {20'b0, 5'd1, 4'b0, cmderr};

   // command register
   // [31:24]: cmdtype (0: access register)
   // [22:20]: aarsize (2: 32-bit, 3: 64-bit)
   // [17]: transfer (1: do transfer)
   // [16]: write (1: write, 0: read)
   // [15:0]: regno (register number)

   always_ff @(posedge clk or negedge rst_n) begin
      if (!rst_n) begin
         dmcontrol  <= 32'h0;
         command    <= 32'b0;
         data0      <= 32'b0;
         cmderr     <= 3'b0;
         dbg_cmd_valid <= 1'b0;
      end else if (dmactive) begin
         dbg_cmd_valid <= 1'b0;
         if (dmi_reg_en) begin
            if (dmi_reg_wr_en) begin
               case (dmi_reg_addr)
                  7'h10: dmcontrol <= dmi_reg_wdata;
                  7'h17: begin
                     command <= dmi_reg_wdata;
                     if (dec_tlu_dbg_halted) begin
                        dbg_cmd_valid <= 1'b1;
                        dbg_cmd_addr  <= {16'b0, dmi_reg_wdata[15:0]};
                        dbg_cmd_wrdata <= data0;
                        dbg_cmd_write <= dmi_reg_wdata[16];
                        dbg_cmd_type  <= dmi_reg_wdata[31:24] == 8'h0 ? 2'b00 : 2'b01; // register vs csr (simplified)
                        dbg_cmd_size  <= dmi_reg_wdata[21:20];
                        cmderr <= 3'b0;
                     end else begin
                        cmderr <= 3'd4; // wrong state
                     end
                  end
                  7'h04: data0 <= dmi_reg_wdata;
                  default: ;
               endcase
            end
         end

         if (core_dbg_cmd_done) begin
            if (!dbg_cmd_write) data0 <= core_dbg_rddata;
            if (core_dbg_cmd_fail) cmderr <= 3'd3; // exception
         end
      end else begin
         dmcontrol <= 32'h0;
         if (dmi_reg_en && dmi_reg_wr_en && dmi_reg_addr == 7'h10)
            dmcontrol[0] <= dmi_reg_wdata[0];
      end
   end

   // DMI Read
   always_comb begin
      dmi_reg_rdata = 32'b0;
      dmi_reg_status = 2'b0; // 0: Success
      if (dmi_reg_en && !dmi_reg_wr_en) begin
         case (dmi_reg_addr)
            7'h10: dmi_reg_rdata = dmcontrol;
            7'h11: dmi_reg_rdata = dmstatus;
            7'h16: dmi_reg_rdata = abstractcs;
            7'h17: dmi_reg_rdata = command;
            7'h04: dmi_reg_rdata = data0;
            default: dmi_reg_rdata = 32'b0;
         endcase
      end
   end

endmodule
