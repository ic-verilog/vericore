/*
 * File: verim_iccm.v
 * Purpose: Instruction Closely Coupled Memory (ICCM).
 *          Uses a Single-Port RAM with arbitration between Core and AXI Slave.
 */

`include "verim_riscv_defines.v"

module verim_iccm (
  input  wire              clk,
  input  wire              rst_n,

  // Core Interface (Fetch/Store)
  input  wire              stall,
  input  wire [`XLEN-1:0]  core_req_addr,
  input  wire              core_req_valid,
  input  wire              core_req_is_inst,
  input  wire              core_req_we,
  input  wire [7:0]        core_req_be,
  input  wire [63:0]       core_req_wdata,
  output wire [63:0]       core_rdata,
  output reg               core_rvalid,
  output reg  [`XLEN-1:0]  core_raddr,

  // AXI Master Interface (for external fetch)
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

  reg  [63:0]       core_rdata_r;
  reg               core_rvalid_r;
  reg  [`XLEN-1:0]  core_raddr_r;


  // --- Address Decoding ---
  wire is_iccm_range = (core_req_addr[31:0] >= 32'h8000_0000) && (core_req_addr[31:0] < (32'h8000_0000 + `ICCM_SIZE));
  wire [ADDR_WIDTH-1:0] iccm_addr = core_req_addr[ADDR_WIDTH+ADDR_LSB-1:ADDR_LSB];
  wire [ADDR_WIDTH-1:0] s_addr_w = s_axi_awaddr[ADDR_WIDTH+ADDR_LSB-1:ADDR_LSB];
  wire [ADDR_WIDTH-1:0] s_addr_r = s_axi_araddr[ADDR_WIDTH+ADDR_LSB-1:ADDR_LSB];

  // --- Arbitration Logic ---
  // Priority: Core Fetch > AXI Slave
  wire core_active = core_req_valid && is_iccm_range;
  wire s_axi_active = (s_axi_awvalid && s_axi_wvalid) || s_axi_arvalid;
  
  // Conflict happens if AXI Slave wants access while Core is fetching
  wire conflict = core_active && s_axi_active;
  
  // AXI Slave Ready signals: only ready if no core request
  assign s_axi_awready = !core_active;
  assign s_axi_wready  = !core_active;
  assign s_axi_arready = !core_active;

  // RAM Control Signals
  wire [ADDR_WIDTH-1:0] ram_addr = core_active ? iccm_addr : (s_axi_awvalid ? s_addr_w : s_addr_r);
  wire [63:0]           ram_din  = core_active ? core_req_wdata : s_axi_wdata;
  wire                  ram_wen  = core_active ? core_req_we : (!core_active && (s_axi_awvalid && s_axi_wvalid));
  wire [7:0]            ram_be   = core_active ? core_req_be : s_axi_wstrb;
  wire                  ram_en   = core_active || (s_axi_active && !conflict);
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

  // --- AXI Master FSM (External Fetch) ---
  reg [1:0] m_state;
  localparam M_IDLE = 2'd0, M_WAIT_READY = 2'd1, M_WAIT_DATA = 2'd2;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      m_axi_araddr <= 64'b0; m_axi_arvalid <= 1'b0; m_state <= M_IDLE;
    end else begin
      case (m_state)
        M_IDLE: if (core_req_valid && !is_iccm_range) begin
          m_axi_araddr <= core_req_addr; m_axi_arvalid <= 1'b1; m_state <= M_WAIT_READY;
        end
        M_WAIT_READY: if (m_axi_arready) begin m_axi_arvalid <= 1'b0; m_state <= M_WAIT_DATA; end
        M_WAIT_DATA:  if (m_axi_rvalid) m_state <= M_IDLE;
      endcase
    end
  end

  // --- Response Logic ---
  reg is_iccm_range_q;
  reg internal_rvalid_q;
  reg is_inst_q;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      is_iccm_range_q   <= 1'b1;
      internal_rvalid_q <= 1'b1;
      is_inst_q         <= 1'b0;
    end else begin
      // Track if the request in the previous cycle was an internal hit
      if (core_req_valid) begin
        is_iccm_range_q   <= is_iccm_range;
        internal_rvalid_q <= is_iccm_range;
        is_inst_q         <= core_req_is_inst;
      end else begin
        internal_rvalid_q <= 1'b0;
      end
    end
  end

  // Combinational selection of data and valid signals
  // ram_dout is already registered by the RAM model
  reg [`XLEN-1:0]  core_req_addr_r;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)     core_req_addr_r <= 64'h0000_0000;
    else            core_req_addr_r <=core_req_addr ;
  end


  //stall to  next cycle to  real inst
  reg stall_r;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)     stall_r <= 1'b0;
    else            stall_r <= stall;
  end

  wire [63:0] core_rdata_pre  = is_iccm_range_q ? ram_dout : m_axi_rdata;
  wire [63:0] core_rdata_post = is_inst_q ? (core_rdata_pre >> (core_raddr[2:0] * 8)) : core_rdata_pre;

  always @(posedge clk or negedge rst_n) begin
	if (!rst_n)  begin 
            core_rdata_r   <= 64'h0000_0000;
            core_rvalid_r  <= 1'b0;
            core_raddr_r   <= 64'h0000_0000;	
	end  else begin
            core_rdata_r   <= core_rdata    ; 
            core_rvalid_r  <= core_rvalid   ;
            core_raddr_r   <= core_raddr    ; 
	end	
  end

  assign core_rdata  = stall_r? core_rdata_r  :   core_rdata_post;
  assign core_rvalid = stall_r? core_rvalid_r :   internal_rvalid_q || m_axi_rvalid;
  assign core_raddr  = stall_r? core_raddr_r  :   internal_rvalid_q ?   core_req_addr_r :         m_axi_araddr;



  reg s_rvalid_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) s_rvalid_q <= 1'b0;
    else        s_rvalid_q <= s_axi_arvalid && s_axi_arready;
  end
  assign s_axi_rvalid = s_rvalid_q;
  assign s_axi_rdata  = ram_dout;

  endmodule
