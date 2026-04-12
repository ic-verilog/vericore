/*
 * File: verim_pic.v
 * Purpose: Programmable Interrupt Controller (PIC) for RISC-V.
 *          Parameterized design supporting multiple interrupt sources.
 *          Provides an APB-Lite interface for configuration.
 * Author: ic-verilog@qq.com (modified from reference)
 */

`include "verim_riscv_defines.v"

module verim_pic #(
    parameter RV_PIC_TOTAL_INT_PLUS1 = 257,  // Total interrupts + 1 (default 256 external interrupts)
    parameter ADDR_WIDTH = 16                // APB address width
)(
    input  wire              clk,
    input  wire              rst_n,

    // Interrupt sources
    input  wire [RV_PIC_TOTAL_INT_PLUS1-2:0] irq,

    // CPU Interface
    output reg               meip,  // Machine External Interrupt Pending

    // APB-Lite Slave Interface
    input  wire [ADDR_WIDTH-1:0] paddr,
    input  wire              psel,
    input  wire              penable,
    input  wire              pwrite,
    input  wire [31:0]       pwdata,
    output reg  [31:0]       prdata,
    output wire              pready
);

    // Internal parameters
    localparam IRQ_NUM = RV_PIC_TOTAL_INT_PLUS1 - 1;
    localparam IRQ_REG_NUM = (IRQ_NUM + 31) / 32;
    localparam IRQ_IDX_WIDTH = $clog2(IRQ_NUM);

    // Register Offsets
    localparam IRQ_PENDING_BASE = 16'h0000;
    localparam IRQ_ENABLE_BASE  = 16'h0100;
    localparam IRQ_CLAIM_ADDR   = 16'h0200;

    // Internal Registers
    reg [IRQ_NUM-1:0] irq_pending;
    reg [IRQ_NUM-1:0] irq_enable;
    reg [IRQ_IDX_WIDTH-1:0] highest_priority_irq;

    // Interrupt Synchronization and Edge Detection
    reg [IRQ_NUM-1:0] irq_sync;
    reg [IRQ_NUM-1:0] irq_sync_d;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            irq_sync   <= {IRQ_NUM{1'b0}};
            irq_sync_d <= {IRQ_NUM{1'b0}};
        end else begin
            irq_sync   <= irq;
            irq_sync_d <= irq_sync;
        end
    end

    wire [IRQ_NUM-1:0] irq_edge = irq_sync & ~irq_sync_d;

    // Pending Register Logic (Write 1 to Clear)
    wire [IRQ_NUM-1:0] write_mask = {{ (IRQ_NUM>32 ? IRQ_NUM-32 : 0) {1'b0} }, 32'hFFFFFFFF};
    wire [7:0] reg_idx = paddr[7:0] >> 2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            irq_pending <= {IRQ_NUM{1'b0}};
        end else begin
            // Capture rising edges
            irq_pending <= (irq_pending | irq_edge);

            // APB Write to Clear
            if (psel && penable && pwrite && (paddr[ADDR_WIDTH-1:8] == IRQ_PENDING_BASE[ADDR_WIDTH-1:8])) begin
                if (reg_idx < 8'd8) begin
                    irq_pending <= (irq_pending | irq_edge) & ~( ({ {(IRQ_NUM>32 ? IRQ_NUM-32 : 0){1'b0}}, pwdata } & write_mask) << (reg_idx * 32) );
                end
            end
        end
    end

    // Enable Register Logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            irq_enable <= {IRQ_NUM{1'b0}};
        end else if (psel && penable && pwrite && (paddr[ADDR_WIDTH-1:8] == IRQ_ENABLE_BASE[ADDR_WIDTH-1:8])) begin
            if (reg_idx < 8'd8) begin
                irq_enable <= (irq_enable & ~(write_mask << (reg_idx * 32))) | 
                              (({ {(IRQ_NUM>32 ? IRQ_NUM-32 : 0){1'b0}}, pwdata } & write_mask) << (reg_idx * 32));
            end
        end
    end

    // Priority Encoder (Highest index has highest priority)
    integer j;
    always @(*) begin
        highest_priority_irq = {IRQ_IDX_WIDTH{1'b0}};
        for (j = 0; j < IRQ_NUM; j = j + 1) begin
            if (irq_pending[j] && irq_enable[j]) begin
                highest_priority_irq = j[IRQ_IDX_WIDTH-1:0];
            end
        end
    end

    // meip Signal Generation
    always @(*) begin
        meip = |(irq_pending & irq_enable);
    end

    // APB Read Logic (Combinatorial)
    always @(*) begin
        prdata = 32'h0;
        if (psel && !pwrite) begin
            if (paddr[ADDR_WIDTH-1:8] == IRQ_PENDING_BASE[ADDR_WIDTH-1:8]) begin
                if (reg_idx < 8'd8)
                    prdata = irq_pending[reg_idx*32 +: 32];
            end
            else if (paddr[ADDR_WIDTH-1:8] == IRQ_ENABLE_BASE[ADDR_WIDTH-1:8]) begin
                if (reg_idx < 8'd8)
                    prdata = irq_enable[reg_idx*32 +: 32];
            end
            else if (paddr[ADDR_WIDTH-1:0] == IRQ_CLAIM_ADDR) begin
                prdata = {{(32-IRQ_IDX_WIDTH){1'b0}}, highest_priority_irq};
            end
        end
    end

    assign pready = psel;

endmodule
