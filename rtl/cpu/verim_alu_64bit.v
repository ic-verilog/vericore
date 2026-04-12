// -----------------------------------------------------------------------------
// Purpose: 64-bit Arithmetic Logic Unit (ALU). It performs basic arithmetic, 
//          logical, and shift operations for both 64-bit and 32-bit (word) 
//          RISC-V instructions.
// Author: ic-verilog@qq.com
// -----------------------------------------------------------------------------

`include "verim_riscv_defines.v"

module verim_alu_64bit (
    input  wire [4:0]        alu_op,
    input  wire [`XLEN-1:0]  op_a,
    input  wire [`XLEN-1:0]  op_b,
    output reg  [`XLEN-1:0]  result,
    output wire              cmp_eq,
    output wire              cmp_lt,
    output wire              cmp_ltu
);

    // Comparison Wires
    
    // cmp_eq: True if operand A equals operand B. Used for branch/set instructions.
    assign cmp_eq  = (op_a == op_b);
    
    // cmp_lt: True if operand A is less than operand B (signed comparison).
    assign cmp_lt  = ($signed(op_a) < $signed(op_b));
    
    // cmp_ltu: True if operand A is less than operand B (unsigned comparison).
    assign cmp_ltu = (op_a < op_b);

    // Shift Amounts
    wire [5:0] shamt64 = op_b[5:0];
    wire [4:0] shamt32 = op_b[4:0];

    // Word Operation Intermediates (32-bit)
    wire [31:0] op_a_32 = op_a[31:0];
    wire [31:0] op_b_32 = op_b[31:0];
    reg  [31:0] res_32;
    reg  [127:0] mul_full;

    // always @(*): Combinational logic for the ALU result. It computes the 
    // result based on the alu_op selection, supporting both 64-bit operations 
    // and 32-bit word operations with sign extension.
    always @(*) begin
        mul_full = 128'b0;
        case (alu_op)
            // --- RV64I Base Instructions ---
            `ALU_ADD:  result = op_a + op_b;
            `ALU_SUB:  result = op_a - op_b;
            `ALU_AND:  result = op_a & op_b;
            `ALU_OR:   result = op_a | op_b;
            `ALU_XOR:  result = op_a ^ op_b;
            `ALU_SLL:  result = op_a << shamt64;
            `ALU_SRL:  result = op_a >> shamt64;
            `ALU_SRA:  result = $signed(op_a) >>> shamt64;
            `ALU_SLT:  result = {63'b0, cmp_lt};
            `ALU_SLTU: result = {63'b0, cmp_ltu};

            // --- RV64M Multiply/Divide Instructions ---
            `ALU_MUL:    result = op_a * op_b;
            `ALU_MULH:   begin
                mul_full = $signed(op_a) * $signed(op_b);
                result = mul_full[127:64];
            end
            `ALU_MULHU:  begin
                mul_full = op_a * op_b;
                result = mul_full[127:64];
            end
            `ALU_MULHSU: begin
                mul_full = $signed(op_a) * $signed({1'b0, op_b});
                result = mul_full[127:64];
            end
            `ALU_DIV:    begin
                if (op_b == 64'b0)
                    result = {64{1'b1}}; // Division by zero
                else if (op_a == {1'b1, 63'b0} && op_b == {64{1'b1}})
                    result = {1'b1, 63'b0}; // Overflow
                else
                    result = $signed(op_a) / $signed(op_b);
            end
            `ALU_DIVU:   begin
                if (op_b == 64'b0)
                    result = {64{1'b1}};
                else
                    result = op_a / op_b;
            end
            `ALU_REM:    begin
                if (op_b == 64'b0)
                    result = op_a;
                else if (op_a == {1'b1, 63'b0} && op_b == {64{1'b1}})
                    result = 64'b0;
                else
                    result = $signed(op_a) % $signed(op_b);
            end
            `ALU_REMU:   begin
                if (op_b == 64'b0)
                    result = op_a;
                else
                    result = op_a % op_b;
            end
            `ALU_MULW:   begin
                res_32 = op_a_32 * op_b_32;
                result = {{32{res_32[31]}}, res_32};
            end
            `ALU_DIVW:   begin
                if (op_b_32 == 32'b0)
                    res_32 = {32{1'b1}};
                else if (op_a_32 == {1'b1, 31'b0} && op_b_32 == {32{1'b1}})
                    res_32 = {1'b1, 31'b0};
                else
                    res_32 = $signed(op_a_32) / $signed(op_b_32);
                result = {{32{res_32[31]}}, res_32};
            end
            `ALU_DIVUW:  begin
                if (op_b_32 == 32'b0)
                    res_32 = {32{1'b1}};
                else
                    res_32 = op_a_32 / op_b_32;
                result = {{32{res_32[31]}}, res_32};
            end
            `ALU_REMW:   begin
                if (op_b_32 == 32'b0)
                    res_32 = op_a_32;
                else if (op_a_32 == {1'b1, 31'b0} && op_b_32 == {32{1'b1}})
                    res_32 = 32'b0;
                else
                    res_32 = $signed(op_a_32) % $signed(op_b_32);
                result = {{32{res_32[31]}}, res_32};
            end
            `ALU_REMUW:  begin
                if (op_b_32 == 32'b0)
                    res_32 = op_a_32;
                else
                    res_32 = op_a_32 % op_b_32;
                result = {{32{res_32[31]}}, res_32};
            end

            // --- RV64W Word Instructions (Result sign-extended to 64-bit) ---
            `ALU_ADDW: begin
                res_32 = op_a_32 + op_b_32;
                result = {{32{res_32[31]}}, res_32};
            end
            `ALU_SUBW: begin
                res_32 = op_a_32 - op_b_32;
                result = {{32{res_32[31]}}, res_32};
            end
            `ALU_SLLW: begin
                res_32 = op_a_32 << shamt32;
                result = {{32{res_32[31]}}, res_32};
            end
            `ALU_SRLW: begin
                res_32 = op_a_32 >> shamt32;
                result = {{32{res_32[31]}}, res_32};
            end
            `ALU_SRAW: begin
                res_32 = $signed(op_a_32) >>> shamt32;
                result = {{32{res_32[31]}}, res_32};
            end

            default:   result = op_a + op_b;
        endcase
    end

`ifdef SIM_PRINT
    /* verilator lint_off STMTDLY */
    always @(alu_op or op_a or op_b) begin
        #1; // Delay to allow combinational result to settle
        if (result !== 64'hx)
            $display("Time %t: [ALU] op=%b, a=%h, b=%h, res=%h", $time, alu_op, op_a, op_b, result);
    end
    /* verilator lint_on STMTDLY */
`endif

endmodule
