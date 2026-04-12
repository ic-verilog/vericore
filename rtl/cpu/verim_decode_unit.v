/*
 * File: verim_decode_unit.v
 * Purpose: Single instruction decode unit for full RV64I support.
 * Author: ic-verilog@qq.com
 */

`include "verim_riscv_defines.v"

module verim_decode_unit (
  input  wire              clk,
  input  wire [31:0]       inst,

  output wire [4:0]        rs1_addr,
  output wire [4:0]        rs2_addr,
  output wire [4:0]        rd_addr,
  output wire              reg_wen,
  output wire              is_alu,
  output wire              is_load,
  output wire              is_store,
  output wire              is_complex, // Must use Pipe I0
  output wire              op_b_sel,   // 0: rs2, 1: imm
  output wire              is_ebreak,
  output wire              is_csr,
  output wire              is_mret,
  output wire              is_dret,
  output wire              is_ecall,
  output wire              is_amo,
  output wire              is_vec,
  output wire              is_vset,
  output wire              is_m_ext,
  output wire              is_fence,
  output reg  [4:0]        amo_op,
  output reg  [4:0]        alu_op,
  output reg  [`XLEN-1:0]  imm
);

  wire [6:0] opcode_raw = inst[6:0];
  wire [1:0] op_type = inst[1:0]; // 2'b11 for 32-bit, others for 16-bit
  reg [31:0] decompress_inst;

  // Decompressor logic
  always @(*) begin
    if (op_type == 2'b11) begin
      decompress_inst = inst;
    end else begin
      // Default to NOP
      decompress_inst = 32'h00000013;
      case (op_type)
        2'b00: begin // Quadrant 0
          case (inst[15:13])
            3'b000: begin // C.ADDI4SPN
              if (inst[12:5] != 8'b0)
                decompress_inst = {2'b0, inst[10:7], inst[12:11], inst[5], inst[6], 2'b0, 5'd2, 3'b000, 2'b01, inst[4:2], 7'h13};
            end
            3'b010: begin // C.LW
              decompress_inst = {5'b0, inst[5], inst[12:10], inst[6], 2'b0, 2'b01, inst[9:7], 3'b010, 2'b01, inst[4:2], 7'h03};
            end
            3'b110: begin // C.SW
              decompress_inst = {5'b0, inst[5], inst[12], 2'b01, inst[4:2], 2'b01, inst[9:7], 3'b010, inst[11:10], inst[6], 2'b0, 7'h23};
            end
            default: ;
          endcase
        end
        2'b01: begin // Quadrant 1
          case (inst[15:13])
            3'b000: begin // C.ADDI
              if (inst[11:7] != 5'b0)
                decompress_inst = {{6{inst[12]}}, inst[12], inst[6:2], inst[11:7], 3'b000, inst[11:7], 7'h13};
            end
            3'b001: begin // C.ADDIW
              if (inst[11:7] != 5'b0)
                decompress_inst = {{6{inst[12]}}, inst[12], inst[6:2], inst[11:7], 3'b000, inst[11:7], 7'h1b};
            end
            3'b010: begin // C.LI
              decompress_inst = {{6{inst[12]}}, inst[12], inst[6:2], 5'b0, 3'b000, inst[11:7], 7'h13};
            end
            3'b011: begin // C.LUI or C.ADDI16SP
              if (inst[11:7] == 5'd2)
                decompress_inst = {{2{inst[12]}}, inst[12], inst[4:3], inst[5], inst[2], inst[6], 4'b0, 5'd2, 3'b000, 5'd2, 7'h13};
              else
                decompress_inst = { {14{inst[12]}}, inst[12], inst[6:2], inst[11:7], 7'h37 };
            end
            3'b101: begin // C.J
              decompress_inst = { inst[12], inst[8], inst[10:9], inst[6], inst[7], inst[2], inst[11], inst[5:3], {9{inst[12]}}, 5'b0, 7'h6f };
            end
            3'b110: begin // C.BEQZ
              decompress_inst = { {3{inst[12]}}, inst[12], inst[6:5], inst[2], 5'b0, 2'b01, inst[9:7], 3'b000, inst[11:10], inst[4:3], 1'b0, 7'h63 };
            end
            3'b111: begin // C.BNEZ
              decompress_inst = { {3{inst[12]}}, inst[12], inst[6:5], inst[2], 5'b0, 2'b01, inst[9:7], 3'b001, inst[11:10], inst[4:3], 1'b0, 7'h63 };
            end
            default: ;
          endcase
        end
        2'b10: begin // Quadrant 2
          case (inst[15:13])
            3'b000: begin // C.SLLI
              decompress_inst = {6'b0, inst[12], inst[6:2], inst[11:7], 3'b001, inst[11:7], 7'h13};
            end
            3'b100: begin
              if (inst[12] == 1'b0 && inst[6:2] == 5'b0) // C.JR
                decompress_inst = {12'b0, inst[11:7], 3'b000, 5'b0, 7'h67};
              else if (inst[12] == 1'b0 && inst[6:2] != 5'b0) // C.MV
                decompress_inst = {7'b0, inst[6:2], 5'b0, 3'b000, inst[11:7], 7'h33};
              else if (inst[12] == 1'b1 && inst[6:2] == 5'b0) // C.JALR
                decompress_inst = {12'b0, inst[11:7], 3'b000, 5'd1, 7'h67};
              else if (inst[12] == 1'b1 && inst[6:2] != 5'b0) // C.ADD
                decompress_inst = {7'b0, inst[6:2], inst[11:7], 3'b000, inst[11:7], 7'h33};
            end
            default: ;
          endcase
        end
        default: decompress_inst = 32'h00000013;
      endcase
    end
  end

  wire [6:0] opcode = decompress_inst[6:0];
  wire [2:0] funct3 = decompress_inst[14:12];
  wire [6:0] funct7 = decompress_inst[31:25];

  wire is_branch  = (opcode == 7'h63);
  wire is_jal     = (opcode == 7'h6f);
  wire is_jalr    = (opcode == 7'h67);


  assign rs1_addr = decompress_inst[19:15];
  assign rs2_addr = decompress_inst[24:20];
  assign rd_addr  = decompress_inst[11:7];

  assign is_m_ext = ((opcode == 7'h33) || (opcode == 7'h3b)) && (funct7 == 7'h01);
  wire is_mul     = is_m_ext && (funct3[2] == 1'b0);
  wire is_div     = is_m_ext && (funct3[2] == 1'b1);

  assign is_alu   = (opcode == 7'h33) || (opcode == 7'h13) || (opcode == 7'h3b) || (opcode == 7'h1b) ||
                    (opcode == 7'h37) || (opcode == 7'h17);

  assign is_load  = (opcode == 7'h03);
  assign is_store = (opcode == 7'h23);
  assign is_ebreak = (opcode == 7'h73) && (inst[31:20] == 12'h001) && (funct3 == 3'b000);
  assign is_csr    = (opcode == 7'h73) && (funct3 != 3'b000);

  // CSR write logic: CSRRW/CSRRWI always write. CSRRS/C write unless rs1 is x0.
  wire is_csr_write = is_csr && (funct3[1:0] == 2'b01 || (funct3[1:0] != 2'b01 && rs1_addr != 5'd0));

  assign is_mret   = (opcode == 7'h73) && (decompress_inst[31:20] == 12'h302) && (funct3 == 3'b000);
  assign is_dret   = (opcode == 7'h73) && (decompress_inst[31:20] == 12'h7b2) && (funct3 == 3'b000);
  assign is_ecall  = (opcode == 7'h73) && (decompress_inst[31:20] == 12'h000) && (funct3 == 3'b000);
  assign is_fence  = (opcode == 7'h0f);
  assign is_amo    = (opcode == `OPCODE_AMO);
  assign is_vec    = (opcode == `OPCODE_OP_V);
  assign is_vset   = is_vec && (funct3 == 3'b111);

  // --- Dual-Issue Constraint Logic ---
  // 1. Absolutely must be serial (no parallel execution possible)
  wire must_be_serial = is_amo || is_div || is_mret || is_dret || is_ecall || is_ebreak || is_vec || is_fence;

  // 2. Conservative serial (could be optimized in high-performance cores)
  wire conservative_serial = is_load || is_store || is_branch || is_jalr || is_csr_write;

  assign is_complex = must_be_serial || conservative_serial;

  assign reg_wen  = (is_alu) || is_load || is_csr || is_amo || is_jal || is_jalr || (is_vset && rd_addr != 5'd0);
  assign op_b_sel = (opcode != 7'h33 && opcode != 7'h3b && opcode != `OPCODE_AMO && opcode != `OPCODE_OP_V);


  always @(*) begin
    // Immediate Generation
    case (opcode)
      7'h13, 7'h1b, 7'h03, 7'h67: // I-type, Load, JALR
        imm = {{52{decompress_inst[31]}}, decompress_inst[31:20]};
      7'h23: // S-type (Store)
        imm = {{52{decompress_inst[31]}}, decompress_inst[31:25], decompress_inst[11:7]};
      7'h63: // B-type (Branch)
        imm = {{51{decompress_inst[31]}}, decompress_inst[31], decompress_inst[7], decompress_inst[30:25], decompress_inst[11:8], 1'b0};
      7'h37, 7'h17: // U-type (LUI, AUIPC)
        imm = {{32{decompress_inst[31]}}, decompress_inst[31:12], 12'b0};
      7'h6f: // J-type (JAL)
        imm = {{43{decompress_inst[31]}}, decompress_inst[31], decompress_inst[19:12], decompress_inst[20], decompress_inst[30:21], 1'b0};
      default:
        imm = 64'b0;
    endcase

    // AMO Opcode Generation
    amo_op = decompress_inst[31:27];

    // ALU Opcode Generation
    case (opcode)
      `OPCODE_AMO: alu_op = `ALU_ADD; // ALU is used for address calc in EX1
      7'h33: begin // RV64I R-type or RV64M
        if (funct7 == 7'h01) begin // RV64M
          case (funct3)
            3'b000: alu_op = `ALU_MUL;
            3'b001: alu_op = `ALU_MULH;
            3'b010: alu_op = `ALU_MULHSU;
            3'b011: alu_op = `ALU_MULHU;
            3'b100: alu_op = `ALU_DIV;
            3'b101: alu_op = `ALU_DIVU;
            3'b110: alu_op = `ALU_REM;
            3'b111: alu_op = `ALU_REMU;
            default: alu_op = `ALU_MUL;
          endcase
        end else begin // RV64I
          case (funct3)
            3'b000: alu_op = funct7[5] ? `ALU_SUB : `ALU_ADD;
            3'b001: alu_op = `ALU_SLL;
            3'b010: alu_op = `ALU_SLT;
            3'b011: alu_op = `ALU_SLTU;
            3'b100: alu_op = `ALU_XOR;
            3'b101: alu_op = funct7[5] ? `ALU_SRA : `ALU_SRL;
            3'b110: alu_op = `ALU_OR;
            3'b111: alu_op = `ALU_AND;
            default: alu_op = `ALU_ADD;
          endcase
        end
      end
      7'h13: begin // RV64I I-type
        case (funct3)
          3'b000: alu_op = `ALU_ADD;
          3'b001: alu_op = `ALU_SLL;
          3'b010: alu_op = `ALU_SLT;
          3'b011: alu_op = `ALU_SLTU;
          3'b100: alu_op = `ALU_XOR;
          3'b101: alu_op = funct7[5] ? `ALU_SRA : `ALU_SRL;
          3'b110: alu_op = `ALU_OR;
          3'b111: alu_op = `ALU_AND;
          default: alu_op = `ALU_ADD;
        endcase
      end
      7'h3b: begin // RV64W R-type or RV64M Word
        if (funct7 == 7'h01) begin // RV64M Word
          case (funct3)
            3'b000: alu_op = `ALU_MULW;
            3'b100: alu_op = `ALU_DIVW;
            3'b101: alu_op = `ALU_DIVUW;
            3'b110: alu_op = `ALU_REMW;
            3'b111: alu_op = `ALU_REMUW;
            default: alu_op = `ALU_MULW;
          endcase
        end else begin // RV64W
          case (funct3)
            3'b000: alu_op = funct7[5] ? `ALU_SUBW : `ALU_ADDW;
            3'b001: alu_op = `ALU_SLLW;
            3'b101: alu_op = funct7[5] ? `ALU_SRAW : `ALU_SRLW;
            default: alu_op = `ALU_ADDW; // Fixed from `ALU_ADD to `ALU_ADDW for consistency
          endcase
        end
      end
      7'h1b: begin // RV64W I-type
        case (funct3)
          3'b000: alu_op = `ALU_ADDW;
          3'b001: alu_op = `ALU_SLLW;
          3'b101: alu_op = funct7[5] ? `ALU_SRAW : `ALU_SRLW;
          default: alu_op = `ALU_ADD;
        endcase
      end
      7'h03, 7'h23: alu_op = `ALU_ADD;
      7'h6f, 7'h67: alu_op = `ALU_ADD; // Jumps use ADD for PC+4
      default: alu_op = `ALU_ADD;
    endcase
  end


endmodule
