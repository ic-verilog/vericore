/*
 * File: verim_riscv_defines.v
 * Purpose: Global definitions and constants for the RISC-V core.
 *          Includes architectural parameters (XLEN, ILEN), ALU operation codes, and memory map definitions.
 * Author: ic-verilog@qq.com
 */

// RISC-V Defines and Constants
`ifndef RISCV_DEFINES_V
`define RISCV_DEFINES_V

`define XLEN 64
`define ILEN 32
`define ILEN_DUAL 64

// Debug Print Control
`define SIM_PRINT

// ALU Operation Codes
`define ALU_ADD   5'b00000
`define ALU_SUB   5'b00001
`define ALU_SLL   5'b00010
`define ALU_SLT   5'b00011
`define ALU_SLTU  5'b00100
`define ALU_XOR   5'b00101
`define ALU_SRL   5'b00110
`define ALU_SRA   5'b00111
`define ALU_OR    5'b01000
`define ALU_AND   5'b01001

// RV64W (Word) Operations
`define ALU_ADDW  5'b10000
`define ALU_SUBW  5'b10001
`define ALU_SLLW  5'b10010
`define ALU_SRLW  5'b10110
`define ALU_SRAW  5'b10111

// RV64M Multiply/Divide Operations
`define ALU_MUL    5'b01010
`define ALU_MULH   5'b01011
`define ALU_MULHSU 5'b01100
`define ALU_MULHU  5'b01101
`define ALU_DIV    5'b01110
`define ALU_DIVU   5'b01111
`define ALU_REM    5'b11000
`define ALU_REMU   5'b11001
`define ALU_MULW   5'b11010
`define ALU_DIVW   5'b11011
`define ALU_DIVUW  5'b11100
`define ALU_REMW   5'b11101
`define ALU_REMUW  5'b11110

// Atomic Operation Codes (AMO)
`define AMO_LR      5'b00010
`define AMO_SC      5'b00011
`define AMO_SWAP    5'b00001
`define AMO_ADD     5'b00000
`define AMO_XOR     5'b00100
`define AMO_AND     5'b01100
`define AMO_OR      5'b01000
`define AMO_MIN     5'b10000
`define AMO_MAX     5'b10100
`define AMO_MINU    5'b11000
`define AMO_MAXU    5'b11100

// Instruction Opcodes
`define OPCODE_AMO  7'b0101111
`define OPCODE_OP_V 7'b1010111

// Vector Parameters
`define VLEN 128
`define VLENB (`VLEN/8)

// Vector CSR Addresses
`define CSR_VTYPE  12'h00A
`define CSR_VL     12'h00C
`define CSR_VLENB  12'h00B
`define CSR_VCSR   12'h00F
`define CSR_VXSAT  12'h009

// Memory Map
`define ICCM_BASE   64'h0000_0000_8000_0000
`define ICCM_SIZE   (128 * 1024)
`define DCCM_BASE   64'h0000_0000_8000_2000
`define DCCM_SIZE   (128 * 1024)
`define PIC_BASE    64'h0000_0000_1000_0000
`define PIC_SIZE    1024

`endif
