/*
 * File: verim_riscv_tb.v
 * Purpose: Top-level Testbench for the Vericore RISC-V Core.
 *          Simulates the core with a simple memory model and monitors execution.
 */

`timescale 1ns/1ps
`include "verim_riscv_defines.v"

module verim_riscv_tb;

  reg clk;
  reg rst_n;

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 100MHz
  end

  // Reset generation
  initial begin
    rst_n = 0;
    #100;
    rst_n = 1;
  end

  // AXI Master Interfaces (Core -> Testbench)
  wire [63:0] m_axi_inst_araddr;
  wire        m_axi_inst_arvalid;
  reg         m_axi_inst_arready;
  reg  [63:0] m_axi_inst_rdata;
  reg         m_axi_inst_rvalid;

  wire [63:0] m_axi_data_awaddr;
  wire        m_axi_data_awvalid;
  reg         m_axi_data_awready;
  wire [63:0] m_axi_data_wdata;
  wire        m_axi_data_wvalid;
  reg         m_axi_data_wready;
  wire [63:0] m_axi_data_araddr;
  wire        m_axi_data_arvalid;
  reg         m_axi_data_arready;
  reg  [63:0] m_axi_data_rdata;
  reg         m_axi_data_rvalid;

  // Instantiate the Core
  verim_riscv_core_top u_core (
    .clk(clk),
    .rst_n(rst_n),
    
    // Instruction AXI Master
    .m_axi_inst_araddr(m_axi_inst_araddr),
    .m_axi_inst_arvalid(m_axi_inst_arvalid),
    .m_axi_inst_arready(m_axi_inst_arready),
    .m_axi_inst_rdata(m_axi_inst_rdata),
    .m_axi_inst_rvalid(m_axi_inst_rvalid),
    
    // Data AXI Master
    .m_axi_data_awaddr(m_axi_data_awaddr),
    .m_axi_data_awvalid(m_axi_data_awvalid),
    .m_axi_data_awready(m_axi_data_awready),
    .m_axi_data_wdata(m_axi_data_wdata),
    .m_axi_data_wvalid(m_axi_data_wvalid),
    .m_axi_data_wready(m_axi_data_wready),
    .m_axi_data_araddr(m_axi_data_araddr),
    .m_axi_data_arvalid(m_axi_data_arvalid),
    .m_axi_data_arready(m_axi_data_arready),
    .m_axi_data_rdata(m_axi_data_rdata),
    .m_axi_data_rvalid(m_axi_data_rvalid),
    
    // Slave AXI (Not used in this simple TB)
    .s_axi_awaddr(64'b0),
    .s_axi_awvalid(1'b0),
    .s_axi_awready(),
    .s_axi_wdata(64'b0),
    .s_axi_wstrb(8'b0),
    .s_axi_wvalid(1'b0),
    .s_axi_wready(),
    .s_axi_araddr(64'b0),
    .s_axi_arvalid(1'b0),
    .s_axi_arready(),
    .s_axi_rdata(),
    .s_axi_rvalid()
  );

  // --- Simple Memory Model for I-Cache (Instruction Fetch) ---
  reg [63:0] inst_mem [0:4095]; // 32KB
  integer i;
  initial begin
    for (i=0; i<4096; i=i+1) inst_mem[i] = 64'h0000001300000013; // nop
    $readmemh("program.hex", inst_mem);
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      m_axi_inst_arready <= 1'b1;
      m_axi_inst_rvalid  <= 1'b0;
      m_axi_inst_rdata   <= 64'b0;
    end else begin
      if (m_axi_inst_arvalid && m_axi_inst_arready) begin
        m_axi_inst_rdata  <= inst_mem[(m_axi_inst_araddr - 64'h8000_0000) >> 3];
        m_axi_inst_rvalid <= 1'b1;
      end else begin
        m_axi_inst_rvalid <= 1'b0;
      end
    end
  end

  // --- Simple Memory Model for D-Cache (Data Access) ---
  reg [63:0] data_mem [0:4095]; // 32KB

  initial begin
    for (i=0; i<16384; i=i+1) u_core.u_iccm.u_ram.mem[i] = 64'h0000001300000013; // nop
    $readmemh("program.hex", u_core.u_iccm.u_ram.mem);
  end
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      m_axi_data_awready <= 1'b1;
      m_axi_data_wready  <= 1'b1;
      m_axi_data_arready <= 1'b1;
      m_axi_data_rvalid  <= 1'b0;
      m_axi_data_rdata   <= 64'b0;
    end else begin
      // Write logic
      if (m_axi_data_awvalid && m_axi_data_wvalid) begin
        data_mem[(m_axi_data_awaddr - 64'h9000_0000) >> 3] <= m_axi_data_wdata;
      end
      // Read logic
      if (m_axi_data_arvalid && m_axi_data_arready) begin
        m_axi_data_rdata  <= data_mem[(m_axi_data_araddr - 64'h9000_0000) >> 3];
        m_axi_data_rvalid <= 1'b1;
      end else begin
        m_axi_data_rvalid <= 1'b0;
      end
    end
  end

  // Monitor and Simulation Control
  initial begin
    $fsdbDumpfile("verim_riscv.fsdb");
    $fsdbDumpvars(0, verim_riscv_tb);
    
    #20000; // Run for 20us
`ifdef SIM_PRINT
    $display("Simulation Finished.");
`endif
    $finish;
  end

endmodule
