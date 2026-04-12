/*
 * File: verim_dccm.v
 * Purpose: Data Tightly Coupled Memory (DCCM).
 *          Uses a Single-Port RAM with arbitration between Core and AXI Slave.
 */

`include "verim_riscv_defines.v"

module verim_dccm (
  input  wire              clk,
  input  wire              rst_n,

  // Core Interface (Load/Store)
  input  wire              core_req_valid,
  input  wire              core_req_we,
  input  wire [7:0]        core_req_be,
  input  wire [`XLEN-1:0]  core_req_addr,
  input  wire [`XLEN-1:0]  core_req_wdata,
  output wire [`XLEN-1:0]  core_rdata,
  output wire              core_rvalid,

  // AXI Master Interface
  output reg  [63:0]       m_axi_awaddr,
  output reg               m_axi_awvalid,
  input  wire              m_axi_awready,
  output reg  [63:0]       m_axi_wdata,
  output reg               m_axi_wvalid,
  input  wire              m_axi_wready,
  output reg  [63:0]       m_axi_araddr,
  output reg               m_axi_arvalid,
  input  wire              m_axi_arready,
  input  wire [63:0]       m_axi_rdata,
  input  wire              m_axi_rvalid,

  // AXI Slave Interface
  input  wire [63:0]       s_axi_awaddr,
  input  wire              s_axi_awvalid,
  output wire              s_axi_awready,
  input  wire [63:0]       s_axi_wdata,
  input  wire [7:0]        s_axi_wstrb,
  input  wire              s_axi_wvalid,
  output wire              s_axi_wready,
  input  wire [63:0]       s_axi_araddr,
  input  wire              s_axi_arvalid,
  output wire              s_axi_arready,
  output wire [63:0]       s_axi_rdata,
  output wire              s_axi_rvalid
);

  localparam ADDR_LSB = 3;
  localparam ADDR_WIDTH = 14;

  // --- Address Decoding ---
  wire is_dccm_range = (core_req_addr >= `DCCM_BASE) && (core_req_addr < (`DCCM_BASE + `DCCM_SIZE));
  wire [ADDR_WIDTH-1:0] dccm_addr = core_req_addr[ADDR_WIDTH+ADDR_LSB-1:ADDR_LSB];
  wire [ADDR_WIDTH-1:0] s_addr_w = s_axi_awaddr[ADDR_WIDTH+ADDR_LSB-1:ADDR_LSB];
  wire [ADDR_WIDTH-1:0] s_addr_r = s_axi_araddr[ADDR_WIDTH+ADDR_LSB-1:ADDR_LSB];

  // --- Arbitration Logic ---
  // Priority: Core LSU > AXI Slave
  wire core_active = core_req_valid && is_dccm_range;
  wire s_axi_active = (s_axi_awvalid && s_axi_wvalid) || s_axi_arvalid;
  
  // AXI Slave Ready signals: only ready if no core request
  assign s_axi_awready = !core_active;
  assign s_axi_wready  = !core_active;
  assign s_axi_arready = !core_active;

  // RAM Control Signals
  wire [ADDR_WIDTH-1:0] ram_addr = core_active ? dccm_addr : (s_axi_awvalid ? s_addr_w : s_addr_r);
  wire [63:0]           ram_din  = core_active ? core_req_wdata : s_axi_wdata;
  wire                  ram_wen  = core_active ? core_req_we : (s_axi_awvalid && s_axi_wvalid);
  wire [7:0]            ram_be   = core_active ? core_req_be : s_axi_wstrb;
  wire                  ram_en   = core_active || s_axi_active;
  wire [63:0]           ram_dout;

  verim_ram_sp_model #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(64)
  ) u_ram (
    .clk(clk),
    .addr(ram_addr),
    .din(ram_din),
    .wen(ram_wen),
    .be(ram_be),
    .en(ram_en),
    .dout(ram_dout)
  );

  // --- AXI Master FSM (External Data Access) ---
  reg [2:0] m_state;
  localparam M_IDLE = 3'd0, M_WR_ADDR = 3'd1, M_RD_ADDR = 3'd3, M_RD_WAIT = 3'd4;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      m_axi_awaddr <= 64'b0; m_axi_awvalid <= 1'b0; m_axi_wdata <= 64'b0; m_axi_wvalid <= 1'b0;
      m_axi_araddr <= 64'b0; m_axi_arvalid <= 1'b0; m_state <= M_IDLE;
    end else begin
      case (m_state)
        M_IDLE: if (core_req_valid && !is_dccm_range) begin
          if (core_req_we) begin
            m_axi_awaddr <= core_req_addr; m_axi_awvalid <= 1'b1;
            m_axi_wdata  <= core_req_wdata; m_axi_wvalid  <= 1'b1; m_state <= M_WR_ADDR;
          end else begin
            m_axi_araddr <= core_req_addr; m_axi_arvalid <= 1'b1; m_state <= M_RD_ADDR;
          end
        end
        M_WR_ADDR: begin
          if (m_axi_awready) m_axi_awvalid <= 1'b0;
          if (m_axi_wready)  m_axi_wvalid  <= 1'b0;
          if (!m_axi_awvalid && !m_axi_wvalid) m_state <= M_IDLE;
        end
        M_RD_ADDR: if (m_axi_arready) begin m_axi_arvalid <= 1'b0; m_state <= M_RD_WAIT; end
        M_RD_WAIT: if (m_axi_rvalid) m_state <= M_IDLE;
      endcase
    end
  end

  // --- Response Logic ---
  reg m_axi_rvalid_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) m_axi_rvalid_q <= 1'b0;
    else        m_axi_rvalid_q <= (m_state == M_WR_ADDR && m_axi_awready && m_axi_wready);
  end

  reg core_req_valid_q;
  reg is_dccm_range_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      core_req_valid_q <= 1'b0;
      is_dccm_range_q  <= 1'b0;
    end else begin
      core_req_valid_q <= core_req_valid;
      is_dccm_range_q  <= is_dccm_range;
    end
  end

  assign core_rvalid = is_dccm_range_q ? core_req_valid_q : (m_axi_rvalid || m_axi_rvalid_q);
  assign core_rdata  = is_dccm_range_q ? ram_dout : m_axi_rdata;

  reg s_rvalid_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) s_rvalid_q <= 1'b0;
    else        s_rvalid_q <= s_axi_arvalid && s_axi_arready;
  end
  assign s_axi_rvalid = s_rvalid_q;
  assign s_axi_rdata  = ram_dout;

endmodule
