/*
 * File: verim_riscv_core_top.v
 * Purpose: Top-level module for the Vericore MPU.
 */

`include "verim_riscv_defines.v"

module verim_riscv_core_top (
  input  wire              clk,
  /* verilator lint_off SYNCASYNCNET */
  input  wire              rst_n,
  /* verilator lint_on SYNCASYNCNET */

  // AXI Master Interface (Instruction)
  output wire [63:0]       m_axi_inst_araddr,
  output wire              m_axi_inst_arvalid,
  input  wire              m_axi_inst_arready,
  input  wire [63:0]       m_axi_inst_rdata,
  input  wire              m_axi_inst_rvalid,

  // AXI Master Interface (Data)
  output wire [63:0]       m_axi_data_awaddr,
  output wire              m_axi_data_awvalid,
  input  wire              m_axi_data_awready,
  output wire [63:0]       m_axi_data_wdata,
  output wire              m_axi_data_wvalid,
  input  wire              m_axi_data_wready,
  output wire [63:0]       m_axi_data_araddr,
  output wire              m_axi_data_arvalid,
  input  wire              m_axi_data_arready,
  input  wire [63:0]       m_axi_data_rdata,
  input  wire              m_axi_data_rvalid,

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
  output wire              s_axi_rvalid,

  // Interrupts
  input  wire [255:0]      irq,

  // JTAG
  input  wire              trst_n_jtag,
  input  wire              tck,
  input  wire              tms,
  input  wire              tdi,
  output wire              tdo
);
  wire [4:0]        ex5_out_addr_0;
  wire [`XLEN-1:0]  ex5_out_data_0;
  wire              ex5_out_wen_0;
  wire [4:0]        ex5_out_addr_1;
  wire [`XLEN-1:0]  ex5_out_data_1;
  wire              ex5_out_wen_1;

  // --- Internal Wires ---
  wire [`XLEN-1:0] if1_out_pc;
  wire             if1_out_valid;
  wire [`XLEN-1:0]      if2_out_pc;
  wire [`ILEN_DUAL-1:0] if2_out_inst;
  wire                  if2_out_valid;
  wire [`XLEN-1:0] dec_pc_0, dec_pc_1;
  wire [31:0]      dec_inst_0, dec_inst_1;
  wire             dec_valid_0, dec_valid_1;
  wire [1:0]       dec_pop_count;
  wire             align_ready;
  wire [`XLEN-1:0] fetch_pc_for_btb;
  wire             btb_predict_taken;
  wire [`XLEN-1:0] btb_predict_target;
  wire stall, fetch_stall, pipe_flush;
  wire [`XLEN-1:0] branch_target;
  wire branch_taken;
  reg halt_q;
  wire halt;
  wire [`XLEN-1:0] icache_req_addr;
  wire             icache_req_valid;
  wire [63:0]      icache_rdata;
  wire             icache_rvalid;
  wire [`XLEN-1:0] icache_raddr;

  wire             dmem_req_valid, dmem_req_we, dmem_rvalid;
  wire [7:0]       dmem_req_be;
  wire [`XLEN-1:0] dmem_req_addr, dmem_req_wdata, dmem_rdata;
  wire [`XLEN-1:0] dccm_rdata;
  wire             dccm_rvalid;
  reg              dmem_req_pending;
  wire is_s_iccm, is_s_dccm;
  wire [63:0] s_axi_rdata_iccm, s_axi_rdata_dccm;
  wire s_axi_rvalid_iccm, s_axi_rvalid_dccm;
  wire [`XLEN-1:0] csr_rdata_i0;
  wire             intr_pending, meip;
  wire [31:0]      scoreboard_busy_mask, scoreboard_load_busy_mask, scoreboard_long_busy_mask;


  // Branch Logic resolved in EX1
  wire             branch_resolve_valid;
  wire [`XLEN-1:0] branch_resolve_pc;
  wire [`XLEN-1:0] branch_resolve_target;
  wire             branch_resolve_taken;

  // Decode/EX Wires
  wire [`XLEN-1:0] id_out_pc_0, id_out_pc_1;
  wire [31:0]      id_out_inst_0, id_out_inst_1;
  wire [`XLEN-1:0] id_out_rs1_data_0, id_out_rs2_data_0, id_out_rs1_data_1, id_out_rs2_data_1;
  wire [4:0]       id_out_rd_addr_0, id_out_rs1_addr_0, id_out_rs2_addr_0;
  wire [4:0]       id_out_rd_addr_1, id_out_rs1_addr_1, id_out_rs2_addr_1;
  wire             id_out_reg_wen_0, id_out_reg_wen_1;
  wire             id_out_is_alu_0, id_out_is_alu_1;
  wire             id_out_is_load_0, id_out_is_load_1;
  wire             id_out_is_store_0, id_out_is_store_1;
  wire             id_out_is_late_alu_0, id_out_is_late_alu_1;
  wire             id_out_op_b_sel_0, id_out_op_b_sel_1;
  wire             id_out_is_ebreak_0, id_out_is_ebreak_1;
  wire             id_out_is_csr_0, id_out_is_mret_0, id_out_is_dret_0, id_out_is_ecall_0;
  wire             id_out_is_csr_1, id_out_is_mret_1, id_out_is_dret_1, id_out_is_ecall_1;
  wire             id_out_is_amo_0, id_out_is_amo_1;
  wire             id_out_is_fence_0, id_out_is_fence_1;
  wire [4:0]       id_out_amo_op_0, id_out_amo_op_1;
  wire             id_out_is_vec_0, id_out_is_vec_1;
  wire             id_out_is_vset_0, id_out_is_vset_1;
  wire [4:0]       id_out_alu_op_0, id_out_alu_op_1;
  wire [`XLEN-1:0] id_out_imm_0, id_out_imm_1;
  wire             id_out_valid_0, id_out_valid_1;

  // EX1 Outputs
  wire [`XLEN-1:0] ex1_out_pc_0, ex1_out_pc_1;
  wire [31:0]      ex1_out_inst_0, ex1_out_inst_1;
  wire [`XLEN-1:0] ex1_out_alu_result_0, ex1_out_alu_result_1;
  wire [`XLEN-1:0] ex1_out_rs2_data_0, ex1_out_rs2_data_1;
  wire             id_out_is_m_ext_0, id_out_is_m_ext_1;
  wire             wb_out_is_m_ext_0, wb_out_is_m_ext_1;
  wire [4:0]       ex1_out_rd_addr_0, ex1_out_rd_addr_1;
  wire             ex1_out_reg_wen_0, ex1_out_reg_wen_1;
  wire             ex1_out_is_load_0, ex1_out_is_load_1;
  wire             ex1_out_is_store_0, ex1_out_is_store_1;
  wire             ex1_out_is_late_alu_0, ex1_out_is_late_alu_1;
  wire             ex1_out_op_b_sel_0, ex1_out_op_b_sel_1;
  wire             ex1_out_is_ebreak_0, ex1_out_is_ebreak_1;
  wire             ex1_out_is_csr_0, ex1_out_is_mret_0, ex1_out_is_dret_0, ex1_out_is_ecall_0;
  wire             ex1_out_is_csr_1, ex1_out_is_mret_1, ex1_out_is_dret_1, ex1_out_is_ecall_1;
  wire             ex1_out_is_amo_0, ex1_out_is_amo_1;
  wire [4:0]       ex1_out_amo_op_0, ex1_out_amo_op_1;
  wire [4:0]       ex1_out_alu_op_0, ex1_out_alu_op_1;
  wire [`XLEN-1:0] ex1_out_imm_0, ex1_out_imm_1;
  wire [4:0]       ex1_out_rs1_addr_0, ex1_out_rs1_addr_1, ex1_out_rs2_addr_0, ex1_out_rs2_addr_1;
  wire [`XLEN-1:0] ex1_out_rs1_data_0, ex1_out_rs1_data_1;
  wire             ex1_out_valid_0, ex1_out_valid_1;

  // EX2 Outputs
  wire [`XLEN-1:0] ex2_out_pc_0, ex2_out_pc_1;
  wire [31:0]      ex2_out_inst_0, ex2_out_inst_1;
  wire [`XLEN-1:0] ex2_out_alu_result_0, ex2_out_alu_result_1;
  wire [`XLEN-1:0] ex2_out_lsu_data_0, ex2_out_lsu_data_1;
  wire [`XLEN-1:0] ex2_out_rs2_data_0, ex2_out_rs2_data_1;
  wire [4:0]       ex2_out_rd_addr_0, ex2_out_rd_addr_1;
  wire             ex2_out_reg_wen_0, ex2_out_reg_wen_1;
  wire             ex2_out_is_load_0, ex2_out_is_load_1;
  wire             ex2_out_is_store_0, ex2_out_is_store_1;
  wire             ex2_out_is_late_alu_0, ex2_out_is_late_alu_1;
  wire             ex2_out_op_b_sel_0, ex2_out_op_b_sel_1;
  wire             ex2_out_is_ebreak_0, ex2_out_is_ebreak_1;
  wire             ex2_out_is_csr_0, ex2_out_is_mret_0, ex2_out_is_dret_0, ex2_out_is_ecall_0;
  wire             ex2_out_is_csr_1, ex2_out_is_mret_1, ex2_out_is_dret_1, ex2_out_is_ecall_1;
  wire             ex2_out_is_amo_0, ex2_out_is_amo_1;
  wire [4:0]       ex2_out_amo_op_0, ex2_out_amo_op_1;
  wire [4:0]       ex2_out_alu_op_0, ex2_out_alu_op_1;
  wire [`XLEN-1:0] ex2_out_imm_0, ex2_out_imm_1;
  wire [4:0]       ex2_out_rs1_addr_0, ex2_out_rs1_addr_1, ex2_out_rs2_addr_0, ex2_out_rs2_addr_1;
  wire [`XLEN-1:0] ex2_out_rs1_data_0, ex2_out_rs1_data_1;
  wire             ex2_out_valid_0, ex2_out_valid_1;

  // EX3 Outputs
  wire [`XLEN-1:0] ex3_out_pc_0, ex3_out_pc_1;
  wire [31:0]      ex3_out_inst_0, ex3_out_inst_1;
  wire [`XLEN-1:0] ex3_out_alu_result_0, ex3_out_alu_result_1;
  wire [`XLEN-1:0] ex3_out_lsu_data_0, ex3_out_lsu_data_1;
  wire [`XLEN-1:0] ex3_out_rs2_data_0, ex3_out_rs2_data_1;
  wire [4:0]       ex3_out_rd_addr_0, ex3_out_rd_addr_1;
  wire             ex3_out_reg_wen_0, ex3_out_reg_wen_1;
  wire             ex3_out_is_load_0, ex3_out_is_load_1;
  wire             ex3_out_is_store_0, ex3_out_is_store_1;
  wire             ex3_out_is_late_alu_0, ex3_out_is_late_alu_1;
  wire             ex3_out_op_b_sel_0, ex3_out_op_b_sel_1;
  wire             ex3_out_is_ebreak_0, ex3_out_is_ebreak_1;
  wire             ex3_out_is_csr_0, ex3_out_is_mret_0, ex3_out_is_dret_0, ex3_out_is_ecall_0;
  wire             ex3_out_is_csr_1, ex3_out_is_mret_1, ex3_out_is_dret_1, ex3_out_is_ecall_1;
  wire             ex3_out_is_amo_0, ex3_out_is_amo_1;
  wire [4:0]       ex3_out_amo_op_0, ex3_out_amo_op_1;
  wire [4:0]       ex3_out_alu_op_0, ex3_out_alu_op_1;
  wire [`XLEN-1:0] ex3_out_imm_0, ex3_out_imm_1;
  wire [4:0]       ex3_out_rs1_addr_0, ex3_out_rs1_addr_1, ex3_out_rs2_addr_0, ex3_out_rs2_addr_1;
  wire [`XLEN-1:0] ex3_out_rs1_data_0, ex3_out_rs1_data_1;
  wire             ex3_out_valid_0, ex3_out_valid_1;

  // EX4 Outputs
  wire [`XLEN-1:0] ex4_out_pc_0, ex4_out_pc_1;
  wire [31:0]      ex4_out_inst_0, ex4_out_inst_1;
  wire [`XLEN-1:0] ex4_out_mem_addr_0, ex4_out_store_data_0;
  wire [`XLEN-1:0] ex4_out_alu_result_0, ex4_out_alu_result_1, ex4_out_result_1;
  wire [`XLEN-1:0] ex4_out_lsu_data_0, ex4_out_lsu_data_1;
  wire [`XLEN-1:0] ex4_out_rs1_data_0;
  wire [4:0]       ex4_out_rd_addr_0, ex4_out_rd_addr_1;
  wire             ex4_out_reg_wen_0, ex4_out_reg_wen_1;
  wire             ex4_out_is_load_0, ex4_out_is_store_0;
  wire             ex4_out_valid_0, ex4_out_valid_1;
  wire             ex4_out_is_ebreak_0, ex4_out_is_ebreak_1;
  wire             ex4_out_is_csr_0, ex4_out_is_mret_0, ex4_out_is_dret_0, ex4_out_is_ecall_0;
  wire             ex4_out_is_amo_0, ex4_out_is_amo_1;
  wire             ex1_out_is_m_ext_0, ex1_out_is_m_ext_1;
  wire             ex2_out_is_m_ext_0, ex2_out_is_m_ext_1;
  wire             ex3_out_is_m_ext_0, ex3_out_is_m_ext_1;
  wire             ex4_out_is_m_ext_0, ex4_out_is_m_ext_1;
  wire [4:0]       ex4_out_amo_op_0, ex4_out_amo_op_1;
  wire             ex4_out_is_csr_1, ex4_out_is_mret_1, ex4_out_is_dret_1, ex4_out_is_ecall_1;

  // LSU/WB Outputs
  wire [`XLEN-1:0] lsu_out_pc_0;
  wire [31:0]      lsu_out_inst_0;
  wire [`XLEN-1:0] lsu_out_lsu_data_0, lsu_out_alu_result_0, lsu_out_rs1_data_0;
  wire [4:0]       lsu_out_rd_addr_0;
  wire             lsu_out_reg_wen_0;
  wire             lsu_out_is_load_0, lsu_out_is_m_ext_0, lsu_out_valid_0;
  wire             lsu_out_is_csr_0, lsu_out_is_mret_0, lsu_out_is_dret_0, lsu_out_is_ecall_0;
  wire             lsu_out_is_ebreak_0;
  wire [4:0]       rf_rd_addr_0, rf_rd_addr_1;
  wire [`XLEN-1:0] rf_rd_data_0, rf_rd_data_1;
  wire             rf_rd_wen_0, rf_rd_wen_1;
  wire [11:0]      csr_addr_ex1;
  wire [`XLEN-1:0] csr_rs1_data_ex1;
  wire [2:0]       csr_op_ex1;
  wire             csr_ren_ex1, csr_wen_ex1;
  wire             wb_halt;
  wire [4:0]       rf_rs1_addr_0, rf_rs2_addr_0, rf_rs1_addr_1, rf_rs2_addr_1;
  wire [`XLEN-1:0] rf_rs1_data_0, rf_rs2_data_0, rf_rs1_data_1, rf_rs2_data_1;
  wire [4:0]       wb_ex4_rd_addr_0, wb_ex4_rd_addr_1;
  wire [`XLEN-1:0] wb_ex4_rd_data_0, wb_ex4_rd_data_1;
  wire             wb_ex4_rd_wen_0,  wb_ex4_rd_wen_1;

  // Debug/Trap
  wire [31:0] dbg_cmd_addr, dbg_cmd_wrdata;
  wire        dbg_cmd_valid, dbg_cmd_write, dbg_core_rst_l, core_dbg_cmd_done, core_dbg_cmd_fail, dbg_halt_req, dbg_resume_req, dec_tlu_debug_mode, dec_tlu_dbg_halted;
  wire [1:0]  dbg_cmd_type, dbg_cmd_size;
  wire [31:0] core_dbg_rddata;
  wire [`XLEN-1:0] mtvec_out, mepc_out, dpc_out;
  wire enter_debug_mode = dbg_halt_req;
  wire trap_event_wb, mret_event_wb, wb_is_dret_0;
  wire [31:0] wb_inst_0;
  wire [`XLEN-1:0] wb_rs1_data_0;
  wire wb_is_csr_0, wb_is_mret_0, wb_is_ecall_0;

  // Vector
  wire [`XLEN-1:0] vec_rd_data;
  wire [4:0]       vec_rd_addr;
  wire             vec_rd_wen, vec_busy;
  wire [4:0]       final_rd_addr_0;
  wire [`XLEN-1:0] final_rd_data_0;
  wire             final_rd_wen_0;

  // --- Logic ---
  assign is_s_iccm = (s_axi_awaddr >= `ICCM_BASE && s_axi_awaddr < (`ICCM_BASE + `ICCM_SIZE)) || 
                   (s_axi_araddr >= `ICCM_BASE && s_axi_araddr < (`ICCM_BASE + `ICCM_SIZE));
  assign is_s_dccm = (s_axi_awaddr >= `DCCM_BASE && s_axi_awaddr < (`DCCM_BASE + `DCCM_SIZE)) || 
                   (s_axi_araddr >= `DCCM_BASE && s_axi_araddr < (`DCCM_BASE + `DCCM_SIZE));
  assign s_axi_rvalid = is_s_iccm ? s_axi_rvalid_iccm : s_axi_rvalid_dccm;
  assign s_axi_rdata  = is_s_iccm ? s_axi_rdata_iccm : s_axi_rdata_dccm;
  assign s_axi_awready = 1'b1; 
  assign s_axi_wready = 1'b1; 
  assign s_axi_arready = 1'b1;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) dmem_req_pending <= 1'b0;
    else if (dmem_req_valid && !dmem_rvalid) dmem_req_pending <= 1'b1;
    else if (dmem_rvalid) dmem_req_pending <= 1'b0;
  end
  assign halt = halt_q || dec_tlu_debug_mode;
  // FENCE wait logic: If FENCE is in ID stage (id_out_valid_0 && id_out_is_fence_0),
  // stall fetch and decode until scoreboard is empty (all in-flight instructions retired).
  wire fence_stall = (id_out_valid_0 && id_out_is_fence_0 && (scoreboard_busy_mask != 32'b0));
  wire   lsu_stall;
  // to stall  ex1,ex2,ex3,ex4(late alu) and  ex5(wb)
  wire   ex_stall = lsu_stall || halt || (u_lsu.amo_state != 2'd0) ;
  //  stall to stall f1,f2,align,decode.
  assign stall = ex_stall || fence_stall;
  assign fetch_stall = stall || !align_ready || (icache_req_valid && !icache_rvalid);
  assign pipe_flush = branch_taken;

  reg debug_mode_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) debug_mode_q <= 1'b0;
    else if (enter_debug_mode) debug_mode_q <= 1'b1;
    else if (wb_is_dret_0 && lsu_out_valid_0) debug_mode_q <= 1'b0;
  end
  assign dec_tlu_debug_mode = debug_mode_q;
  assign dec_tlu_dbg_halted = debug_mode_q;

  assign wb_is_csr_0 = lsu_out_is_csr_0;
  assign wb_is_mret_0 = lsu_out_is_mret_0;
  assign wb_is_dret_0 = lsu_out_is_dret_0;
  assign wb_is_ecall_0 = lsu_out_is_ecall_0;
  assign wb_inst_0 = lsu_out_inst_0;
  assign wb_rs1_data_0 = lsu_out_rs1_data_0;

  wire trap_event_ex1 = id_out_valid_0 && (id_out_is_ecall_0 || (id_out_is_ebreak_0 && !u_csr.dcsr[15]) || intr_pending);
  wire mret_event_ex1 = id_out_valid_0 && id_out_is_mret_0;
  wire dret_event_ex1 = id_out_valid_0 && id_out_is_dret_0;

  assign branch_taken = branch_resolve_taken || trap_event_ex1 || mret_event_ex1 || dret_event_ex1;
  assign branch_target = trap_event_ex1 ? mtvec_out : (mret_event_ex1 ? mepc_out : (dret_event_ex1 ? dpc_out : branch_resolve_target));

  assign final_rd_addr_0 = vec_rd_wen ? vec_rd_addr : rf_rd_addr_0;
  assign final_rd_data_0 = vec_rd_wen ? vec_rd_data : rf_rd_data_0;
  assign final_rd_wen_0 = rf_rd_wen_0 || vec_rd_wen;

  wire is_dmem_iccm = (dmem_req_addr >= `ICCM_BASE) && (dmem_req_addr < `DCCM_BASE);
  wire iccm_core_req_is_dmem = dmem_req_valid && is_dmem_iccm;
  wire iccm_core_req_valid = icache_req_valid || iccm_core_req_is_dmem;
  wire iccm_core_req_is_inst = !iccm_core_req_is_dmem && icache_req_valid;
  wire [`XLEN-1:0] iccm_core_req_addr = iccm_core_req_is_dmem ? dmem_req_addr : icache_req_addr;
  wire iccm_core_req_we = iccm_core_req_is_dmem ? dmem_req_we : 1'b0;
  wire [7:0] iccm_core_req_be = iccm_core_req_is_dmem ? dmem_req_be : 8'h00;
  wire [63:0] iccm_core_req_wdata = dmem_req_wdata;
  wire [63:0] iccm_core_rdata;
  wire [63:0] iccm_core_raddr;
  wire iccm_core_rvalid;

  reg is_dmem_iccm_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) is_dmem_iccm_q <= 1'b0;
    else        is_dmem_iccm_q <= iccm_core_req_is_dmem;
  end

  assign icache_rdata = iccm_core_rdata;
  assign icache_rvalid = iccm_core_rvalid && !is_dmem_iccm_q;
  assign icache_raddr = iccm_core_raddr ;

  wire dmem_iccm_rvalid = iccm_core_rvalid && is_dmem_iccm_q;

  // --- Modules ---
  verim_iccm u_iccm (
    .clk(clk), .rst_n(rst_n),
    .core_req_addr(iccm_core_req_addr), .core_req_valid(iccm_core_req_valid), 
    .core_req_is_inst(iccm_core_req_is_inst),
    .core_req_we(iccm_core_req_we), .core_req_be(iccm_core_req_be), .core_req_wdata(iccm_core_req_wdata),
    .core_rdata(iccm_core_rdata), .core_rvalid(iccm_core_rvalid),
    .core_raddr(iccm_core_raddr), 
    .stall(fetch_stall), 
    .m_axi_araddr(m_axi_inst_araddr), .m_axi_arvalid(m_axi_inst_arvalid), .m_axi_arready(m_axi_inst_arready), .m_axi_rdata(m_axi_inst_rdata), .m_axi_rvalid(m_axi_inst_rvalid),
    .s_axi_awaddr(s_axi_awaddr), .s_axi_awvalid(s_axi_awvalid && is_s_iccm), .s_axi_awready(),
    .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb), .s_axi_wvalid(s_axi_wvalid && is_s_iccm), .s_axi_wready(),
    .s_axi_araddr(s_axi_araddr), .s_axi_arvalid(s_axi_arvalid && is_s_iccm), .s_axi_arready(), .s_axi_rdata(s_axi_rdata_iccm), .s_axi_rvalid(s_axi_rvalid_iccm)
  );

  wire is_pic_range = (dmem_req_addr >= `PIC_BASE) && (dmem_req_addr < (`PIC_BASE + `PIC_SIZE));
  wire [31:0] pic_prdata;
  wire        pic_pready;
  assign dmem_rvalid = is_pic_range ? pic_pready : (is_dmem_iccm ? dmem_iccm_rvalid : dccm_rvalid);
  assign dmem_rdata  = is_pic_range ? {32'b0, pic_prdata} : (is_dmem_iccm ? iccm_core_rdata : dccm_rdata);
  reg pic_psel_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) pic_psel_q <= 1'b0;
    else        pic_psel_q <= dmem_req_valid && is_pic_range;
  end
  wire pic_psel = dmem_req_valid && is_pic_range;
  wire pic_penable = pic_psel && pic_psel_q;

  verim_pic #(.RV_PIC_TOTAL_INT_PLUS1(257), .ADDR_WIDTH(16)) u_pic (
    .clk(clk), .rst_n(rst_n), .irq(irq), .meip(meip), .paddr(dmem_req_addr[15:0]),
    .psel(pic_psel), .penable(pic_penable), .pwrite(dmem_req_we), .pwdata(dmem_req_wdata[31:0]), .prdata(pic_prdata), .pready(pic_pready)
  );

  verim_dccm u_dccm (
    .clk(clk), .rst_n(rst_n),
    .core_req_valid(dmem_req_valid && !is_pic_range && !is_dmem_iccm), .core_req_we(dmem_req_we), .core_req_be(dmem_req_be), .core_req_addr(dmem_req_addr), .core_req_wdata(dmem_req_wdata), .core_rdata(dccm_rdata), .core_rvalid(dccm_rvalid),

    .m_axi_awaddr(m_axi_data_awaddr), .m_axi_awvalid(m_axi_data_awvalid), .m_axi_awready(m_axi_data_awready),
    .m_axi_wdata(m_axi_data_wdata), .m_axi_wvalid(m_axi_data_wvalid), .m_axi_wready(m_axi_data_wready),
    .m_axi_araddr(m_axi_data_araddr), .m_axi_arvalid(m_axi_data_arvalid), .m_axi_arready(m_axi_data_arready), .m_axi_rdata(m_axi_data_rdata), .m_axi_rvalid(m_axi_data_rvalid),
    .s_axi_awaddr(s_axi_awaddr), .s_axi_awvalid(s_axi_awvalid && is_s_dccm), .s_axi_awready(),
    .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb), .s_axi_wvalid(s_axi_wvalid && is_s_dccm), .s_axi_wready(),
    .s_axi_araddr(s_axi_araddr), .s_axi_arvalid(s_axi_arvalid && is_s_dccm), .s_axi_arready(), .s_axi_rdata(s_axi_rdata_dccm), .s_axi_rvalid(s_axi_rvalid_dccm)
  );

  verim_btb u_btb (
    .clk(clk), .rst_n(rst_n), .flush(pipe_flush), .fetch_pc(fetch_pc_for_btb),
    .predict_taken(btb_predict_taken), .predict_target(btb_predict_target),
    .update_valid(1'b0), .update_pc(64'b0), .update_target(64'b0), .update_taken(1'b0)
  );

  verim_fetch1_stage u_f1 (
    .clk(clk), .rst_n(rst_n), .stall(fetch_stall), .flush(pipe_flush),
    .branch_target(branch_target), .branch_taken(branch_taken),
    .btb_predict_taken(btb_predict_taken), .btb_predict_target(btb_predict_target), .fetch_pc(fetch_pc_for_btb),
    .icache_req_addr(icache_req_addr), .icache_req_valid(icache_req_valid),
    .if1_out_pc(if1_out_pc), .if1_out_valid(if1_out_valid),
    .if1_out_pred_taken(), .if1_out_pred_target()
  );

  verim_fetch2_stage u_f2 (
    .clk(clk), .rst_n(rst_n), .stall(fetch_stall), .flush(pipe_flush),
    .if1_in_pc(if1_out_pc), .if1_in_valid(if1_out_valid),
    .icache_rdata(icache_rdata), .icache_rvalid(icache_rvalid),
    .icache_raddr(icache_raddr), 
    .if2_out_pc(if2_out_pc), .if2_out_inst(if2_out_inst), .if2_out_valid(if2_out_valid)
  );

  verim_align u_align (
    .clk(clk), .rst_n(rst_n), .flush(pipe_flush),
    .if_pc(if2_out_pc), .if_inst(if2_out_inst), .if_valid(if2_out_valid), .if_ready(align_ready),
    .dec_pc_0(dec_pc_0), .dec_inst_0(dec_inst_0), .dec_valid_0(dec_valid_0),
    .dec_pc_1(dec_pc_1), .dec_inst_1(dec_inst_1), .dec_valid_1(dec_valid_1),
    .dec_pop_count(dec_pop_count)
  );

  verim_decode_stage u_dec (
    .clk(clk), .rst_n(rst_n), .stall(stall), .flush(pipe_flush),
    .if2_in_pc_0(dec_pc_0), .if2_in_pc_1(dec_pc_1), .dec_inst_0(dec_inst_0), .dec_inst_1(dec_inst_1), .if2_in_valid(dec_valid_0), .dec_valid_1(dec_valid_1),
    .rf_rs1_addr_0(rf_rs1_addr_0), .rf_rs2_addr_0(rf_rs2_addr_0), .rf_rs1_addr_1(rf_rs1_addr_1), .rf_rs2_addr_1(rf_rs2_addr_1),
    .rf_rs1_data_0(rf_rs1_data_0), .rf_rs2_data_0(rf_rs2_data_0), .rf_rs1_data_1(rf_rs1_data_1), .rf_rs2_data_1(rf_rs2_data_1),
    .scoreboard_busy_mask(scoreboard_busy_mask),
    .load_busy_mask(scoreboard_load_busy_mask),
    .long_busy_mask(scoreboard_long_busy_mask),
    .id_out_pc_0(id_out_pc_0), .id_out_inst_0(id_out_inst_0), .id_out_rs1_data_0(id_out_rs1_data_0), .id_out_rs2_data_0(id_out_rs2_data_0),
    .id_out_rd_addr_0(id_out_rd_addr_0), .id_out_rs1_addr_0(id_out_rs1_addr_0), .id_out_rs2_addr_0(id_out_rs2_addr_0), .id_out_reg_wen_0(id_out_reg_wen_0), .id_out_is_alu_0(id_out_is_alu_0),
    .id_out_is_load_0(id_out_is_load_0), .id_out_is_store_0(id_out_is_store_0), .id_out_is_late_alu_0(id_out_is_late_alu_0),
    .id_out_op_b_sel_0(id_out_op_b_sel_0), .id_out_is_ebreak_0(id_out_is_ebreak_0),
    .id_out_is_csr_0(id_out_is_csr_0), .id_out_is_mret_0(id_out_is_mret_0), .id_out_is_dret_0(id_out_is_dret_0), .id_out_is_ecall_0(id_out_is_ecall_0),
    .id_out_is_amo_0(id_out_is_amo_0), .id_out_amo_op_0(id_out_amo_op_0), .id_out_is_vec_0(id_out_is_vec_0), .id_out_is_vset_0(id_out_is_vset_0), .id_out_is_m_ext_0(id_out_is_m_ext_0), .id_out_is_fence_0(id_out_is_fence_0),
    .id_out_alu_op_0(id_out_alu_op_0), .id_out_imm_0(id_out_imm_0), .id_out_valid_0(id_out_valid_0),
    .id_out_pc_1(id_out_pc_1), .id_out_inst_1(id_out_inst_1), .id_out_rs1_data_1(id_out_rs1_data_1), .id_out_rs2_data_1(id_out_rs2_data_1),
    .id_out_rd_addr_1(id_out_rd_addr_1), .id_out_rs1_addr_1(id_out_rs1_addr_1), .id_out_rs2_addr_1(id_out_rs2_addr_1), .id_out_reg_wen_1(id_out_reg_wen_1), .id_out_is_alu_1(id_out_is_alu_1),
    .id_out_is_load_1(id_out_is_load_1), .id_out_is_store_1(id_out_is_store_1), .id_out_is_late_alu_1(id_out_is_late_alu_1),
    .id_out_op_b_sel_1(id_out_op_b_sel_1), .id_out_is_ebreak_1(id_out_is_ebreak_1),
    .id_out_is_csr_1(id_out_is_csr_1), .id_out_is_mret_1(id_out_is_mret_1), .id_out_is_dret_1(id_out_is_dret_1), .id_out_is_ecall_1(id_out_is_ecall_1),
    .id_out_is_amo_1(id_out_is_amo_1), .id_out_amo_op_1(id_out_amo_op_1), .id_out_is_vec_1(id_out_is_vec_1), .id_out_is_vset_1(id_out_is_vset_1), .id_out_is_m_ext_1(id_out_is_m_ext_1), .id_out_is_fence_1(id_out_is_fence_1),
    .id_out_alu_op_1(id_out_alu_op_1), .id_out_imm_1(id_out_imm_1), .id_out_valid_1(id_out_valid_1),
    .dec_pop_count(dec_pop_count),
    // Debug Interface
    .dbg_cmd_addr(dbg_cmd_addr),
    .dbg_cmd_wrdata(dbg_cmd_wrdata),
    .dbg_cmd_valid(dbg_cmd_valid),
    .dbg_cmd_write(dbg_cmd_write),
    .dbg_cmd_type(dbg_cmd_type),
    .dbg_cmd_size(dbg_cmd_size),
    .core_dbg_rddata(core_dbg_rddata),
    .core_dbg_cmd_done(core_dbg_cmd_done),
    .core_dbg_cmd_fail(core_dbg_cmd_fail)
  );

  verim_rf u_rf (
    .clk(clk), .rst_n(rst_n),
    .rs1_addr_0(rf_rs1_addr_0), .rs1_data_0(rf_rs1_data_0), .rs2_addr_0(rf_rs2_addr_0), .rs2_data_0(rf_rs2_data_0),
    .rs1_addr_1(rf_rs1_addr_1), .rs1_data_1(rf_rs1_data_1), .rs2_addr_1(rf_rs2_addr_1), .rs2_data_1(rf_rs2_data_1),
    .rd_addr_0(final_rd_addr_0), .rd_data_0(final_rd_data_0), .rd_wen_0(final_rd_wen_0),
    .rd_addr_1(rf_rd_addr_1), .rd_data_1(rf_rd_data_1), .rd_wen_1(rf_rd_wen_1)
  );

  wire             wb_out_is_load_0, wb_out_is_load_1;
  wire             wb_is_long_0, wb_is_long_1;

  verim_scoreboard u_sb (
    .clk(clk), .rst_n(rst_n), .flush(1'b0),
    .id_rd_0(id_out_rd_addr_0), .id_wen_0(id_out_reg_wen_0), .id_valid_0(id_out_valid_0),
    .id_rd_1(id_out_rd_addr_1), .id_wen_1(id_out_reg_wen_1), .id_valid_1(id_out_valid_1),
    .id_is_load_0(id_out_is_load_0), .id_is_load_1(id_out_is_load_1),
    .id_is_long_0(id_out_is_m_ext_0), .id_is_long_1(id_out_is_m_ext_1),
    .wb_rd_0(rf_rd_addr_0), .wb_wen_0(rf_rd_wen_0), .wb_valid_0(rf_rd_wen_0),
    .wb_rd_1(rf_rd_addr_1), .wb_wen_1(rf_rd_wen_1), .wb_valid_1(rf_rd_wen_1),
    .wb_is_load_0(wb_out_is_load_0), .wb_is_load_1(wb_out_is_load_1),
    .wb_is_long_0(wb_is_long_0), .wb_is_long_1(wb_is_long_1),
    .busy_mask(scoreboard_busy_mask),
    .load_busy_mask(scoreboard_load_busy_mask),
    .long_busy_mask(scoreboard_long_busy_mask)
  );

  // Forwarding data selection logic
  wire [`XLEN-1:0] fwd_data_e1_0 = ex1_out_is_load_0 ? lsu_out_lsu_data_0 : ex1_out_alu_result_0;
  wire [`XLEN-1:0] fwd_data_e2_0 = ex2_out_is_load_0 ? ex2_out_lsu_data_0 : ex2_out_alu_result_0;
  wire [`XLEN-1:0] fwd_data_e3_0 = ex3_out_is_load_0 ? ex3_out_lsu_data_0 : ex3_out_alu_result_0;
  wire [`XLEN-1:0] fwd_data_e4_0 = ex4_out_alu_result_0;

  wire [`XLEN-1:0] fwd_data_e1_1 = ex1_out_alu_result_1;
  wire [`XLEN-1:0] fwd_data_e2_1 = ex2_out_alu_result_1;
  wire [`XLEN-1:0] fwd_data_e3_1 = ex3_out_alu_result_1;
  wire [`XLEN-1:0] fwd_data_e4_1 = ex4_out_alu_result_1;

  verim_ex1_stage u_ex1 (
    .clk(clk), .rst_n(rst_n), .stall(ex_stall), 
    .flush(pipe_flush),
    .id_in_pc_0(id_out_pc_0), .id_in_inst_0(id_out_inst_0), 
    .id_in_rs1_addr_0(id_out_rs1_addr_0), .id_in_rs2_addr_0(id_out_rs2_addr_0),
    .id_in_rs1_data_0(id_out_rs1_data_0), .id_in_rs2_data_0(id_out_rs2_data_0),
    .id_in_rd_addr_0(id_out_rd_addr_0), .id_in_reg_wen_0(id_out_reg_wen_0), .id_in_is_load_0(id_out_is_load_0), .id_in_is_store_0(id_out_is_store_0),
    .id_in_is_late_alu_0(id_out_is_late_alu_0), .id_in_op_b_sel_0(id_out_op_b_sel_0), .id_in_is_ebreak_0(id_out_is_ebreak_0),
    .id_in_is_csr_0(id_out_is_csr_0), .id_in_is_mret_0(id_out_is_mret_0), .id_in_is_dret_0(id_out_is_dret_0), .id_in_is_ecall_0(id_out_is_ecall_0), .id_in_is_amo_0(id_out_is_amo_0), .id_in_is_m_ext_0(id_out_is_m_ext_0), .id_in_amo_op_0(id_out_amo_op_0),
    .id_in_alu_op_0(id_out_alu_op_0), .id_in_imm_0(id_out_imm_0), .id_in_valid_0(id_out_valid_0),
    .id_in_pc_1(id_out_pc_1), .id_in_inst_1(id_out_inst_1), 
    .id_in_rs1_addr_1(id_out_rs1_addr_1), .id_in_rs2_addr_1(id_out_rs2_addr_1),
    .id_in_rs1_data_1(id_out_rs1_data_1), .id_in_rs2_data_1(id_out_rs2_data_1),
    .id_in_rd_addr_1(id_out_rd_addr_1), .id_in_reg_wen_1(id_out_reg_wen_1), .id_in_is_load_1(id_out_is_load_1), .id_in_is_store_1(id_out_is_store_1),
    .id_in_is_late_alu_1(id_out_is_late_alu_1), .id_in_op_b_sel_1(id_out_op_b_sel_1), .id_in_is_ebreak_1(id_out_is_ebreak_1),
    .id_in_is_csr_1(id_out_is_csr_1), .id_in_is_mret_1(id_out_is_mret_1), .id_in_is_dret_1(id_out_is_dret_1), .id_in_is_ecall_1(id_out_is_ecall_1), .id_in_is_amo_1(id_out_is_amo_1), .id_in_is_m_ext_1(id_out_is_m_ext_1), .id_in_amo_op_1(id_out_amo_op_1),
    .id_in_alu_op_1(id_out_alu_op_1), .id_in_imm_1(id_out_imm_1), .id_in_valid_1(id_out_valid_1),
    .i0_e1_rd(ex1_out_rd_addr_0), .i0_e1_data(fwd_data_e1_0), .i0_e1_wen(ex1_out_reg_wen_0 && ex1_out_valid_0),
    .i1_e1_rd(ex1_out_rd_addr_1), .i1_e1_data(fwd_data_e1_1), .i1_e1_wen(ex1_out_reg_wen_1 && ex1_out_valid_1),
    .i0_e2_rd(ex2_out_rd_addr_0), .i0_e2_data(fwd_data_e2_0), .i0_e2_wen(ex2_out_reg_wen_0 && ex2_out_valid_0),
    .i1_e2_rd(ex2_out_rd_addr_1), .i1_e2_data(fwd_data_e2_1), .i1_e2_wen(ex2_out_reg_wen_1 && ex2_out_valid_1),
    .i0_e3_rd(ex3_out_rd_addr_0), .i0_e3_data(fwd_data_e3_0), .i0_e3_wen(ex3_out_reg_wen_0 && ex3_out_valid_0),
    .i1_e3_rd(ex3_out_rd_addr_1), .i1_e3_data(fwd_data_e3_1), .i1_e3_wen(ex3_out_reg_wen_1 && ex3_out_valid_1),
    .i0_e4_rd(ex4_out_rd_addr_0), .i0_e4_data(fwd_data_e4_0), .i0_e4_wen(ex4_out_reg_wen_0 && ex4_out_valid_0),
    .i1_e4_rd(ex4_out_rd_addr_1), .i1_e4_data(fwd_data_e4_1), .i1_e4_wen(ex4_out_reg_wen_1 && ex4_out_valid_1),
    .i0_e5_rd(ex5_out_addr_0), .i0_e5_data(ex5_out_data_0), .i0_e5_wen(ex5_out_wen_0),
    .i1_e5_rd(ex5_out_addr_1), .i1_e5_data(ex5_out_data_1), .i1_e5_wen(ex5_out_wen_1),
    .ex1_out_pc_0(ex1_out_pc_0), .ex1_out_alu_result_0(ex1_out_alu_result_0), .ex1_out_rs2_data_0(ex1_out_rs2_data_0), .ex1_out_rd_addr_0(ex1_out_rd_addr_0), .ex1_out_reg_wen_0(ex1_out_reg_wen_0),
    .ex1_out_is_load_0(ex1_out_is_load_0), .ex1_out_is_store_0(ex1_out_is_store_0), .ex1_out_is_late_alu_0(ex1_out_is_late_alu_0), .ex1_out_op_b_sel_0(ex1_out_op_b_sel_0), .ex1_out_is_ebreak_0(ex1_out_is_ebreak_0),
    .ex1_out_is_csr_0(ex1_out_is_csr_0), .ex1_out_is_mret_0(ex1_out_is_mret_0), .ex1_out_is_dret_0(ex1_out_is_dret_0), .ex1_out_is_ecall_0(ex1_out_is_ecall_0), .ex1_out_is_amo_0(ex1_out_is_amo_0), .ex1_out_is_m_ext_0(ex1_out_is_m_ext_0), .ex1_out_amo_op_0(ex1_out_amo_op_0), .ex1_out_alu_op_0(ex1_out_alu_op_0), .ex1_out_inst_0(ex1_out_inst_0),
    .ex1_out_imm_0(ex1_out_imm_0), .ex1_out_rs1_addr_0(ex1_out_rs1_addr_0), .ex1_out_rs2_addr_0(ex1_out_rs2_addr_0), .ex1_out_rs1_data_0(ex1_out_rs1_data_0), .ex1_out_valid_0(ex1_out_valid_0),
    .ex1_out_pc_1(ex1_out_pc_1), .ex1_out_inst_1(ex1_out_inst_1), .ex1_out_alu_result_1(ex1_out_alu_result_1), .ex1_out_rs2_data_1(ex1_out_rs2_data_1), .ex1_out_rd_addr_1(ex1_out_rd_addr_1), .ex1_out_reg_wen_1(ex1_out_reg_wen_1),
    .ex1_out_is_load_1(ex1_out_is_load_1), .ex1_out_is_store_1(ex1_out_is_store_1), .ex1_out_is_late_alu_1(ex1_out_is_late_alu_1), .ex1_out_op_b_sel_1(ex1_out_op_b_sel_1), .ex1_out_is_ebreak_1(ex1_out_is_ebreak_1), .ex1_out_alu_op_1(ex1_out_alu_op_1),
    .ex1_out_is_csr_1(ex1_out_is_csr_1), .ex1_out_is_mret_1(ex1_out_is_mret_1), .ex1_out_is_dret_1(ex1_out_is_dret_1), .ex1_out_is_ecall_1(ex1_out_is_ecall_1), .ex1_out_is_amo_1(ex1_out_is_amo_1), .ex1_out_is_m_ext_1(ex1_out_is_m_ext_1), .ex1_out_amo_op_1(ex1_out_amo_op_1),
    .ex1_out_imm_1(ex1_out_imm_1), .ex1_out_rs1_addr_1(ex1_out_rs1_addr_1), .ex1_out_rs2_addr_1(ex1_out_rs2_addr_1), .ex1_out_rs1_data_1(ex1_out_rs1_data_1), .ex1_out_valid_1(ex1_out_valid_1), .ex1_out_branch_taken(branch_resolve_taken), .ex1_out_branch_target(branch_resolve_target),
    .csr_addr_i0(csr_addr_ex1), .csr_rs1_data_i0(csr_rs1_data_ex1), .csr_op_i0(csr_op_ex1), .csr_ren_i0(csr_ren_ex1), .csr_wen_i0(csr_wen_ex1), .csr_rdata_i0(csr_rdata_i0)
  );

  verim_lsu_stage u_lsu (
    .clk(clk), .rst_n(rst_n), .stall(ex_stall), .flush(1'b0),
    .ex1_in_pc_0(ex1_out_pc_0), .ex1_in_inst_0(ex1_out_inst_0), .ex1_in_mem_addr_0(ex1_out_alu_result_0), .ex1_in_store_data_0(ex1_out_rs2_data_0),
    .ex1_in_alu_result_0(ex1_out_alu_result_0), .ex1_in_rs1_data_0(ex1_out_rs1_data_0), .ex1_in_rd_addr_0(ex1_out_rd_addr_0), .ex1_in_reg_wen_0(ex1_out_reg_wen_0),
    .ex1_in_is_load_0(ex1_out_is_load_0), .ex1_in_is_store_0(ex1_out_is_store_0), .ex1_in_is_ebreak_0(ex1_out_is_ebreak_0),
    .ex1_in_is_csr_0(ex1_out_is_csr_0), .ex1_in_is_mret_0(ex1_out_is_mret_0), .ex1_in_is_dret_0(ex1_out_is_dret_0), .ex1_in_is_ecall_0(ex1_out_is_ecall_0), .ex1_in_is_amo_0(ex1_out_is_amo_0), .ex1_in_amo_op_0(ex1_out_amo_op_0), .ex1_in_is_m_ext_0(ex1_out_is_m_ext_0), .ex1_in_valid_0(ex1_out_valid_0),
    .dmem_req_valid(dmem_req_valid), .dmem_req_we(dmem_req_we), .dmem_req_be(dmem_req_be), .dmem_req_addr(dmem_req_addr), .dmem_req_wdata(dmem_req_wdata), .dmem_rdata(dmem_rdata), .dmem_rvalid(dmem_rvalid),
    .lsu_out_pc_0(lsu_out_pc_0), .lsu_out_inst_0(lsu_out_inst_0), .lsu_out_lsu_data_0(lsu_out_lsu_data_0), .lsu_out_alu_result_0(lsu_out_alu_result_0), .lsu_out_rs1_data_0(lsu_out_rs1_data_0),
    .lsu_out_rd_addr_0(lsu_out_rd_addr_0), .lsu_out_reg_wen_0(lsu_out_reg_wen_0), .lsu_out_is_load_0(lsu_out_is_load_0),
    .lsu_out_is_csr_0(lsu_out_is_csr_0), .lsu_out_is_mret_0(lsu_out_is_mret_0), .lsu_out_is_dret_0(lsu_out_is_dret_0), .lsu_out_is_ecall_0(lsu_out_is_ecall_0), .lsu_out_is_m_ext_0(lsu_out_is_m_ext_0), .lsu_out_valid_0(lsu_out_valid_0),
    .lsu_out_is_ebreak_0(lsu_out_is_ebreak_0),
    .lsu_stall(lsu_stall)
  );

  verim_ex2_stage u_ex2 (
    .clk(clk), .rst_n(rst_n), .stall(ex_stall), .flush(1'b0),
    .ex1_in_pc_0(ex1_out_pc_0), .ex1_in_alu_result_0(ex1_out_alu_result_0), .ex1_in_rs2_data_0(ex1_out_rs2_data_0), .ex1_in_rd_addr_0(ex1_out_rd_addr_0), .ex1_in_reg_wen_0(ex1_out_reg_wen_0),
    .ex1_in_is_load_0(ex1_out_is_load_0), .ex1_in_is_store_0(ex1_out_is_store_0), .ex1_in_is_late_alu_0(ex1_out_is_late_alu_0), .ex1_in_op_b_sel_0(ex1_out_op_b_sel_0), .ex1_in_is_ebreak_0(ex1_out_is_ebreak_0), .ex1_in_alu_op_0(ex1_out_alu_op_0),
    .ex1_in_is_csr_0(ex1_out_is_csr_0), .ex1_in_is_mret_0(ex1_out_is_mret_0), .ex1_in_is_dret_0(ex1_out_is_dret_0), .ex1_in_is_ecall_0(ex1_out_is_ecall_0), .ex1_in_is_amo_0(ex1_out_is_amo_0), .ex1_in_is_m_ext_0(ex1_out_is_m_ext_0), .ex1_in_amo_op_0(ex1_out_amo_op_0), .ex1_in_inst_0(ex1_out_inst_0),
    .ex1_in_imm_0(ex1_out_imm_0), .ex1_in_rs1_addr_0(ex1_out_rs1_addr_0), .ex1_in_rs2_addr_0(ex1_out_rs2_addr_0), .ex1_in_rs1_data_0(ex1_out_rs1_data_0), .ex1_in_valid_0(ex1_out_valid_0),
    .ex1_in_pc_1(ex1_out_pc_1), .ex1_in_inst_1(ex1_out_inst_1), .ex1_in_alu_result_1(ex1_out_alu_result_1), .ex1_in_rs2_data_1(ex1_out_rs2_data_1), .ex1_in_rd_addr_1(ex1_out_rd_addr_1), .ex1_in_reg_wen_1(ex1_out_reg_wen_1),
    .ex1_in_is_load_1(ex1_out_is_load_1), .ex1_in_is_store_1(ex1_out_is_store_1), .ex1_in_is_late_alu_1(ex1_out_is_late_alu_1), .ex1_in_op_b_sel_1(ex1_out_op_b_sel_1), .ex1_in_is_ebreak_1(ex1_out_is_ebreak_1), .ex1_in_alu_op_1(ex1_out_alu_op_1),
    .ex1_in_is_csr_1(ex1_out_is_csr_1), .ex1_in_is_mret_1(ex1_out_is_mret_1), .ex1_in_is_dret_1(ex1_out_is_dret_1), .ex1_in_is_ecall_1(ex1_out_is_ecall_1), .ex1_in_is_amo_1(ex1_out_is_amo_1), .ex1_in_is_m_ext_1(ex1_out_is_m_ext_1), .ex1_in_amo_op_1(ex1_out_amo_op_1),
    .ex1_in_imm_1(ex1_out_imm_1), .ex1_in_rs1_addr_1(ex1_out_rs1_addr_1), .ex1_in_rs2_addr_1(ex1_out_rs2_addr_1), .ex1_in_rs1_data_1(ex1_out_rs1_data_1), .ex1_in_valid_1(ex1_out_valid_1),
    .ex1_in_lsu_data_0(lsu_out_lsu_data_0), .ex1_in_lsu_data_1(ex1_out_alu_result_1), // i1 bypasses LSU
    .ex2_out_pc_0(ex2_out_pc_0), .ex2_out_alu_result_0(ex2_out_alu_result_0), .ex2_out_rs2_data_0(ex2_out_rs2_data_0), .ex2_out_rd_addr_0(ex2_out_rd_addr_0), .ex2_out_reg_wen_0(ex2_out_reg_wen_0),
    .ex2_out_is_load_0(ex2_out_is_load_0), .ex2_out_is_store_0(ex2_out_is_store_0), .ex2_out_is_late_alu_0(ex2_out_is_late_alu_0), .ex2_out_op_b_sel_0(ex2_out_op_b_sel_0), .ex2_out_is_ebreak_0(ex2_out_is_ebreak_0), .ex2_out_alu_op_0(ex2_out_alu_op_0),
    .ex2_out_is_csr_0(ex2_out_is_csr_0), .ex2_out_is_mret_0(ex2_out_is_mret_0), .ex2_out_is_dret_0(ex2_out_is_dret_0), .ex2_out_is_ecall_0(ex2_out_is_ecall_0), .ex2_out_is_amo_0(ex2_out_is_amo_0), .ex2_out_is_m_ext_0(ex2_out_is_m_ext_0), .ex2_out_amo_op_0(ex2_out_amo_op_0), .ex2_out_inst_0(ex2_out_inst_0),
    .ex2_out_imm_0(ex2_out_imm_0), .ex2_out_rs1_addr_0(ex2_out_rs1_addr_0), .ex2_out_rs2_addr_0(ex2_out_rs2_addr_0), .ex2_out_rs1_data_0(ex2_out_rs1_data_0), .ex2_out_valid_0(ex2_out_valid_0),
    .ex2_out_pc_1(ex2_out_pc_1), .ex2_out_inst_1(ex2_out_inst_1), .ex2_out_alu_result_1(ex2_out_alu_result_1), .ex2_out_rs2_data_1(ex2_out_rs2_data_1), .ex2_out_rd_addr_1(ex2_out_rd_addr_1), .ex2_out_reg_wen_1(ex2_out_reg_wen_1),
    .ex2_out_is_load_1(ex2_out_is_load_1), .ex2_out_is_store_1(ex2_out_is_store_1), .ex2_out_is_late_alu_1(ex2_out_is_late_alu_1), .ex2_out_op_b_sel_1(ex2_out_op_b_sel_1), .ex2_out_is_ebreak_1(ex2_out_is_ebreak_1), .ex2_out_alu_op_1(ex2_out_alu_op_1),
    .ex2_out_is_csr_1(ex2_out_is_csr_1), .ex2_out_is_mret_1(ex2_out_is_mret_1), .ex2_out_is_dret_1(ex2_out_is_dret_1), .ex2_out_is_ecall_1(ex2_out_is_ecall_1), .ex2_out_is_amo_1(ex2_out_is_amo_1), .ex2_out_is_m_ext_1(ex2_out_is_m_ext_1), .ex2_out_amo_op_1(ex2_out_amo_op_1),
    .ex2_out_imm_1(ex2_out_imm_1), .ex2_out_rs1_addr_1(ex2_out_rs1_addr_1), .ex2_out_rs2_addr_1(ex2_out_rs2_addr_1), .ex2_out_rs1_data_1(ex2_out_rs1_data_1), .ex2_out_valid_1(ex2_out_valid_1),
    .ex2_out_lsu_data_0(ex2_out_lsu_data_0), .ex2_out_lsu_data_1(ex2_out_lsu_data_1)
  );

  verim_ex3_stage u_ex3 (
    .clk(clk), .rst_n(rst_n), .stall(ex_stall), .flush(1'b0),
    .ex2_in_pc_0(ex2_out_pc_0), .ex2_in_alu_result_0(ex2_out_alu_result_0), .ex2_in_rs2_data_0(ex2_out_rs2_data_0), .ex2_in_rd_addr_0(ex2_out_rd_addr_0), .ex2_in_reg_wen_0(ex2_out_reg_wen_0),
    .ex2_in_is_load_0(ex2_out_is_load_0), .ex2_in_is_store_0(ex2_out_is_store_0), .ex2_in_is_late_alu_0(ex2_out_is_late_alu_0), .ex2_in_op_b_sel_0(ex2_out_op_b_sel_0), .ex2_in_is_ebreak_0(ex2_out_is_ebreak_0), .ex2_in_alu_op_0(ex2_out_alu_op_0),
    .ex2_in_is_csr_0(ex2_out_is_csr_0), .ex2_in_is_mret_0(ex2_out_is_mret_0), .ex2_in_is_dret_0(ex2_out_is_dret_0), .ex2_in_is_ecall_0(ex2_out_is_ecall_0), .ex2_in_is_amo_0(ex2_out_is_amo_0), .ex2_in_is_m_ext_0(ex2_out_is_m_ext_0), .ex2_in_amo_op_0(ex2_out_amo_op_0), .ex2_in_inst_0(ex2_out_inst_0),
    .ex2_in_imm_0(ex2_out_imm_0), .ex2_in_rs1_addr_0(ex2_out_rs1_addr_0), .ex2_in_rs2_addr_0(ex2_out_rs2_addr_0), .ex2_in_rs1_data_0(ex2_out_rs1_data_0), .ex2_in_valid_0(ex2_out_valid_0),
    .ex2_in_pc_1(ex2_out_pc_1), .ex2_in_inst_1(ex2_out_inst_1), .ex2_in_alu_result_1(ex2_out_alu_result_1), .ex2_in_rs2_data_1(ex2_out_rs2_data_1), .ex2_in_rd_addr_1(ex2_out_rd_addr_1), .ex2_in_reg_wen_1(ex2_out_reg_wen_1),
    .ex2_in_is_load_1(ex2_out_is_load_1), .ex2_in_is_store_1(ex2_out_is_store_1), .ex2_in_is_late_alu_1(ex2_out_is_late_alu_1), .ex2_in_op_b_sel_1(ex2_out_op_b_sel_1), .ex2_in_is_ebreak_1(ex2_out_is_ebreak_1), .ex2_in_alu_op_1(ex2_out_alu_op_1),
    .ex2_in_is_csr_1(ex2_out_is_csr_1), .ex2_in_is_mret_1(ex2_out_is_mret_1), .ex2_in_is_dret_1(ex2_out_is_dret_1), .ex2_in_is_ecall_1(ex2_out_is_ecall_1), .ex2_in_is_amo_1(ex2_out_is_amo_1), .ex2_in_is_m_ext_1(ex2_out_is_m_ext_1), .ex2_in_amo_op_1(ex2_out_amo_op_1),
    .ex2_in_imm_1(ex2_out_imm_1), .ex2_in_rs1_addr_1(ex2_out_rs1_addr_1), .ex2_in_rs2_addr_1(ex2_out_rs2_addr_1), .ex2_in_rs1_data_1(ex2_out_rs1_data_1), .ex2_in_valid_1(ex2_out_valid_1),
    .ex2_in_lsu_data_0(ex2_out_lsu_data_0), .ex2_in_lsu_data_1(ex2_out_lsu_data_1),
    .ex3_out_pc_0(ex3_out_pc_0), .ex3_out_alu_result_0(ex3_out_alu_result_0), .ex3_out_rs2_data_0(ex3_out_rs2_data_0), .ex3_out_rd_addr_0(ex3_out_rd_addr_0), .ex3_out_reg_wen_0(ex3_out_reg_wen_0),
    .ex3_out_is_load_0(ex3_out_is_load_0), .ex3_out_is_store_0(ex3_out_is_store_0), .ex3_out_is_late_alu_0(ex3_out_is_late_alu_0), .ex3_out_op_b_sel_0(ex3_out_op_b_sel_0), .ex3_out_is_ebreak_0(ex3_out_is_ebreak_0), .ex3_out_alu_op_0(ex3_out_alu_op_0),
    .ex3_out_is_csr_0(ex3_out_is_csr_0), .ex3_out_is_mret_0(ex3_out_is_mret_0), .ex3_out_is_dret_0(ex3_out_is_dret_0), .ex3_out_is_ecall_0(ex3_out_is_ecall_0), .ex3_out_is_amo_0(ex3_out_is_amo_0), .ex3_out_is_m_ext_0(ex3_out_is_m_ext_0), .ex3_out_amo_op_0(ex3_out_amo_op_0), .ex3_out_inst_0(ex3_out_inst_0),
    .ex3_out_imm_0(ex3_out_imm_0), .ex3_out_rs1_addr_0(ex3_out_rs1_addr_0), .ex3_out_rs2_addr_0(ex3_out_rs2_addr_0), .ex3_out_rs1_data_0(ex3_out_rs1_data_0), .ex3_out_valid_0(ex3_out_valid_0),
    .ex3_out_pc_1(ex3_out_pc_1), .ex3_out_inst_1(ex3_out_inst_1), .ex3_out_alu_result_1(ex3_out_alu_result_1), .ex3_out_rs2_data_1(ex3_out_rs2_data_1), .ex3_out_rd_addr_1(ex3_out_rd_addr_1), .ex3_out_reg_wen_1(ex3_out_reg_wen_1),
    .ex3_out_is_load_1(ex3_out_is_load_1), .ex3_out_is_store_1(ex3_out_is_store_1), .ex3_out_is_late_alu_1(ex3_out_is_late_alu_1), .ex3_out_op_b_sel_1(ex3_out_op_b_sel_1), .ex3_out_is_ebreak_1(ex3_out_is_ebreak_1), .ex3_out_alu_op_1(ex3_out_alu_op_1),
    .ex3_out_is_csr_1(ex3_out_is_csr_1), .ex3_out_is_mret_1(ex3_out_is_mret_1), .ex3_out_is_dret_1(ex3_out_is_dret_1), .ex3_out_is_ecall_1(ex3_out_is_ecall_1), .ex3_out_is_amo_1(ex3_out_is_amo_1), .ex3_out_is_m_ext_1(ex3_out_is_m_ext_1), .ex3_out_amo_op_1(ex3_out_amo_op_1),
    .ex3_out_imm_1(ex3_out_imm_1), .ex3_out_rs1_addr_1(ex3_out_rs1_addr_1), .ex3_out_rs2_addr_1(ex3_out_rs2_addr_1), .ex3_out_rs1_data_1(ex3_out_rs1_data_1), .ex3_out_valid_1(ex3_out_valid_1),
    .ex3_out_lsu_data_0(ex3_out_lsu_data_0), .ex3_out_lsu_data_1(ex3_out_lsu_data_1)
  );

  verim_ex4_stage u_ex4 (
    .clk(clk), .rst_n(rst_n), .stall(ex_stall), .flush(1'b0),
    .ex3_in_pc_0(ex3_out_pc_0), .ex3_in_inst_0(ex3_out_inst_0), .ex3_in_alu_result_0(ex3_out_alu_result_0), .ex3_in_rs2_data_0(ex3_out_rs2_data_0), .ex3_in_rd_addr_0(ex3_out_rd_addr_0), .ex3_in_reg_wen_0(ex3_out_reg_wen_0),
    .ex3_in_is_load_0(ex3_out_is_load_0), .ex3_in_is_store_0(ex3_out_is_store_0), .ex3_in_is_late_alu_0(ex3_out_is_late_alu_0), .ex3_in_op_b_sel_0(ex3_out_op_b_sel_0), .ex3_in_is_ebreak_0(ex3_out_is_ebreak_0), .ex3_in_alu_op_0(ex3_out_alu_op_0),
    .ex3_in_is_csr_0(ex3_out_is_csr_0), .ex3_in_is_mret_0(ex3_out_is_mret_0), .ex3_in_is_dret_0(ex3_out_is_dret_0), .ex3_in_is_ecall_0(ex3_out_is_ecall_0), .ex3_in_is_amo_0(ex3_out_is_amo_0), .ex3_in_is_m_ext_0(ex3_out_is_m_ext_0), .ex3_in_amo_op_0(ex3_out_amo_op_0),
    .ex3_in_imm_0(ex3_out_imm_0), .ex3_in_rs1_addr_0(ex3_out_rs1_addr_0), .ex3_in_rs2_addr_0(ex3_out_rs2_addr_0), .ex3_in_rs1_data_0(ex3_out_rs1_data_0), .ex3_in_valid_0(ex3_out_valid_0),
    .ex3_in_pc_1(ex3_out_pc_1), .ex3_in_inst_1(ex3_out_inst_1), .ex3_in_alu_result_1(ex3_out_alu_result_1), .ex3_in_rs2_data_1(ex3_out_rs2_data_1), .ex3_in_rd_addr_1(ex3_out_rd_addr_1), .ex3_in_reg_wen_1(ex3_out_reg_wen_1),
    .ex3_in_is_load_1(ex3_out_is_load_1), .ex3_in_is_store_1(ex3_out_is_store_1), .ex3_in_is_late_alu_1(ex3_out_is_late_alu_1), .ex3_in_op_b_sel_1(ex3_out_op_b_sel_1), .ex3_in_is_ebreak_1(ex3_out_is_ebreak_1), .ex3_in_alu_op_1(ex3_out_alu_op_1),
    .ex3_in_is_csr_1(ex3_out_is_csr_1), .ex3_in_is_mret_1(ex3_out_is_mret_1), .ex3_in_is_dret_1(ex3_out_is_dret_1), .ex3_in_is_ecall_1(ex3_out_is_ecall_1), .ex3_in_is_amo_1(ex3_out_is_amo_1), .ex3_in_is_m_ext_1(ex3_out_is_m_ext_1), .ex3_in_amo_op_1(ex3_out_amo_op_1),
    .ex3_in_imm_1(ex3_out_imm_1), .ex3_in_rs1_addr_1(ex3_out_rs1_addr_1), .ex3_in_rs2_addr_1(ex3_out_rs2_addr_1), .ex3_in_rs1_data_1(ex3_out_rs1_data_1), .ex3_in_valid_1(ex3_out_valid_1),
    .lsu_in_pc_0(lsu_out_pc_0), .lsu_in_inst_0(lsu_out_inst_0), .lsu_in_lsu_data_0(lsu_out_lsu_data_0), .lsu_in_alu_result_0(lsu_out_alu_result_0), .lsu_in_rs1_data_0(lsu_out_rs1_data_0),
    .lsu_in_rd_addr_0(lsu_out_rd_addr_0), .lsu_in_reg_wen_0(lsu_out_reg_wen_0), .lsu_in_is_load_0(lsu_out_is_load_0),
    .lsu_in_is_csr_0(lsu_out_is_csr_0), .lsu_in_is_mret_0(lsu_out_is_mret_0), .lsu_in_is_dret_0(lsu_out_is_dret_0), .lsu_in_is_ecall_0(lsu_out_is_ecall_0), .lsu_in_is_m_ext_0(lsu_out_is_m_ext_0), .lsu_in_valid_0(lsu_out_valid_0), .lsu_in_is_ebreak_0(lsu_out_is_ebreak_0),
    .lsu_in_result_1(lsu_out_result_1), .lsu_in_rd_addr_1(lsu_out_rd_addr_1), .lsu_in_reg_wen_1(lsu_out_reg_wen_1), .lsu_in_is_m_ext_1(lsu_out_is_m_ext_1), .lsu_in_valid_1(lsu_out_valid_1), .lsu_in_is_ebreak_1(lsu_out_is_ebreak_1),
    .ex4_out_pc_0(ex4_out_pc_0), .ex4_out_inst_0(ex4_out_inst_0), .ex4_out_mem_addr_0(ex4_out_mem_addr_0), .ex4_out_store_data_0(ex4_out_store_data_0),
    .ex4_out_lsu_data_0(ex4_out_lsu_data_0), .ex4_out_alu_result_0(ex4_out_alu_result_0), .ex4_out_rs1_data_0(ex4_out_rs1_data_0), .ex4_out_rd_addr_0(ex4_out_rd_addr_0), .ex4_out_reg_wen_0(ex4_out_reg_wen_0),
    .ex4_out_is_load_0(ex4_out_is_load_0), .ex4_out_is_store_0(ex4_out_is_store_0), .ex4_out_amo_op_0(ex4_out_amo_op_0), .ex4_out_is_ebreak_0(ex4_out_is_ebreak_0), .ex4_out_valid_0(ex4_out_valid_0),
    .ex4_out_is_csr_0(ex4_out_is_csr_0), .ex4_out_is_mret_0(ex4_out_is_mret_0), .ex4_out_is_dret_0(ex4_out_is_dret_0), .ex4_out_is_ecall_0(ex4_out_is_ecall_0), .ex4_out_is_amo_0(ex4_out_is_amo_0), .ex4_out_is_m_ext_0(ex4_out_is_m_ext_0),
    .ex4_out_pc_1(ex4_out_pc_1), .ex4_out_inst_1(ex4_out_inst_1), .ex4_out_lsu_data_1(ex4_out_lsu_data_1), .ex4_out_alu_result_1(ex4_out_alu_result_1), .ex4_out_result_1(ex4_out_result_1), .ex4_out_rd_addr_1(ex4_out_rd_addr_1), .ex4_out_reg_wen_1(ex4_out_reg_wen_1),
    .ex4_out_amo_op_1(ex4_out_amo_op_1), .ex4_out_is_csr_1(ex4_out_is_csr_1), .ex4_out_is_mret_1(ex4_out_is_mret_1), .ex4_out_is_dret_1(ex4_out_is_dret_1), .ex4_out_is_ecall_1(ex4_out_is_ecall_1), .ex4_out_is_amo_1(ex4_out_is_amo_1), .ex4_out_is_m_ext_1(ex4_out_is_m_ext_1), .ex4_out_valid_1(ex4_out_valid_1), .ex4_out_is_ebreak_1(ex4_out_is_ebreak_1),
    .halt(wb_halt)
  );

  verim_wb_stage u_wb (
    .clk(clk), .rst_n(rst_n),
    .ex4_in_pc_0(ex4_out_pc_0), .ex4_in_inst_0(ex4_out_inst_0), .ex4_in_rs1_data_0(ex4_out_rs1_data_0), .ex4_in_alu_result_0(ex4_out_alu_result_0), .ex4_in_lsu_data_0(ex4_out_lsu_data_0), .ex4_in_rd_addr_0(ex4_out_rd_addr_0), .ex4_in_reg_wen_0(ex4_out_reg_wen_0),
    .ex4_in_is_load_0(ex4_out_is_load_0), .ex4_in_is_csr_0(ex4_out_is_csr_0), .ex4_in_is_mret_0(ex4_out_is_mret_0), .ex4_in_is_dret_0(ex4_out_is_dret_0), .ex4_in_is_ecall_0(ex4_out_is_ecall_0), .ex4_in_is_m_ext_0(ex4_out_is_m_ext_0), .ex4_in_valid_0(ex4_out_valid_0), .ex4_in_is_ebreak_0(ex4_out_is_ebreak_0),
    .ex4_in_result_1(ex4_out_result_1), .ex4_in_rd_addr_1(ex4_out_rd_addr_1), .ex4_in_reg_wen_1(ex4_out_reg_wen_1), .ex4_in_is_m_ext_1(ex4_out_is_m_ext_1), .ex4_in_valid_1(ex4_out_valid_1), .ex4_in_is_ebreak_1(ex4_out_is_ebreak_1),
    .dbg_cmd_valid(dbg_cmd_valid), .dbg_cmd_write(dbg_cmd_write), .dbg_cmd_type(dbg_cmd_type), .dbg_cmd_addr(dbg_cmd_addr), .dbg_cmd_wrdata(dbg_cmd_wrdata),
    .ex5_out_addr_0(ex5_out_addr_0), .ex5_out_data_0(ex5_out_data_0), .ex5_out_wen_0(ex5_out_wen_0),
    .ex5_out_addr_1(ex5_out_addr_1), .ex5_out_data_1(ex5_out_data_1), .ex5_out_wen_1(ex5_out_wen_1),
    .wb_ex4_rd_addr_0(wb_ex4_rd_addr_0), .wb_ex4_rd_data_0(wb_ex4_rd_data_0), .wb_ex4_rd_wen_0(wb_ex4_rd_wen_0),
    .wb_ex4_rd_addr_1(wb_ex4_rd_addr_1), .wb_ex4_rd_data_1(wb_ex4_rd_data_1), .wb_ex4_rd_wen_1(wb_ex4_rd_wen_1),
    .rf_rd_addr_0(rf_rd_addr_0), .rf_rd_data_0(rf_rd_data_0), .rf_rd_wen_0(rf_rd_wen_0),
    .rf_rd_addr_1(rf_rd_addr_1), .rf_rd_data_1(rf_rd_data_1), .rf_rd_wen_1(rf_rd_wen_1),
    .wb_out_is_load_0(wb_out_is_load_0), .wb_out_is_load_1(wb_out_is_load_1),
    .wb_is_long_0(wb_is_long_0), .wb_is_long_1(wb_is_long_1),
    .halt(wb_halt)
  );

  verim_csr u_csr (
    .clk(clk), .rst_n(rst_n), .csr_addr(csr_addr_ex1), .csr_rs1_data(csr_rs1_data_ex1), .csr_op(csr_op_ex1), .csr_ren(csr_ren_ex1), .csr_wen(csr_wen_ex1), .csr_rdata(csr_rdata_i0),
    .trap_event(trap_event_ex1), .trap_cause(intr_pending ? (64'h8000_0000_0000_0000 | 64'd11) : (id_out_is_ebreak_0 ? 64'd3 : 64'd11)), .trap_pc(id_out_pc_0), .trap_val(64'b0), .mret_event(id_out_valid_0 && id_out_is_mret_0), .dret_event(id_out_valid_0 && id_out_is_dret_0),
    .mtvec_out(mtvec_out), .mepc_out(mepc_out), .dpc_out(dpc_out), .ext_intr(meip), .intr_pending(intr_pending), .inst_retired_0(lsu_out_valid_0), .inst_retired_1(lsu_out_valid_1)
  );

  verim_vec_unit u_vec (
    .clk(clk), .rst_n(rst_n), .stall(ex_stall), .flush(pipe_flush), .pc(id_out_pc_0), .inst(id_out_inst_0), .is_vec(id_out_is_vec_0), .is_vset(id_out_is_vset_0), .rs1_data(rf_rs1_data_0), .rs2_data(rf_rs2_data_0), .valid(id_out_valid_0 && (id_out_is_vec_0 || id_out_is_vset_0)), .vtype(u_csr.vtype), .vl(u_csr.vl), .rd_addr(vec_rd_addr), .rd_data(vec_rd_data), .rd_wen(vec_rd_wen), .busy(vec_busy)
  );

  wire [31:0] jtag_wr_data; wire [6:0] jtag_wr_addr; wire jtag_wr_en, jtag_rd_en; wire [31:0] jtag_rd_data; wire [1:0] jtag_rd_status;
  rvjtag_tap #(.AWIDTH(7)) u_jtag_tap (.trst(trst_n_jtag), .tck(tck), .tms(tms), .tdi(tdi), .tdo(tdo), .tdoEnable(), .wr_data(jtag_wr_data), .wr_addr(jtag_wr_addr), .wr_en(jtag_wr_en), .rd_en(jtag_rd_en), .rd_data(jtag_rd_data), .rd_status(jtag_rd_status), .dmi_reset(), .dmi_hard_reset(), .idle(3'd0), .dmi_stat(2'b0), .jtag_id(31'h45), .version(4'h1));
  dbg u_dbg (.clk(clk), .rst_n(rst_n), .dbg_cmd_addr(dbg_cmd_addr), .dbg_cmd_wrdata(dbg_cmd_wrdata), .dbg_cmd_valid(dbg_cmd_valid), .dbg_cmd_write(dbg_cmd_write), .dbg_cmd_type(dbg_cmd_type), .dbg_cmd_size(dbg_cmd_size), .dbg_core_rst_l(dbg_core_rst_l), .core_dbg_rddata(core_dbg_rddata), .core_dbg_cmd_done(core_dbg_cmd_done), .core_dbg_cmd_fail(core_dbg_cmd_fail), .dbg_dma_bubble(), .dma_dbg_ready(1'b1), .dbg_halt_req(dbg_halt_req), .dbg_resume_req(dbg_resume_req), .dec_tlu_debug_mode(dec_tlu_debug_mode), .dec_tlu_dbg_halted(dec_tlu_dbg_halted), .dmi_reg_addr(jtag_wr_addr), .dmi_reg_wdata(jtag_wr_data), .dmi_reg_en(jtag_wr_en || jtag_rd_en), .dmi_reg_wr_en(jtag_wr_en), .dmi_reg_rdata(jtag_rd_data), .dmi_reg_status(jtag_rd_status));

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) halt_q <= 1'b0;
    // Automatic halt on ebreak disabled to allow software trap handling.
    // TB will finish based on tohost or specific signals.
  end

`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (halt) $display("Time %t: [CORE] HALT asserted! halt_q=%b, debug_mode=%b", $time, halt_q, dec_tlu_debug_mode);
    if (stall) $display("Time %t: [CORE] STALL asserted!", $time);
    if (ex_stall) $display("Time %t: [CORE] EX STALL asserted!", $time);
    if (pipe_flush) $display("Time %t: [CORE] FLUSH asserted! target=%h", $time, branch_target);
  end
`endif

endmodule
