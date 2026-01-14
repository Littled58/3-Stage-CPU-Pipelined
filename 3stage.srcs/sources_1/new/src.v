`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.10.2025 11:56:37
// Design Name: 
// Module Name: src
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
// 3-stage Pipelined CPU with Clock Gating
// R-type instruction format: [15:12]=opcode, [11:8]=rd, [7:4]=rs1, [3:0]=rs2
// Opcodes: 0=ADD, 1=SUB, 2=AND, 3=OR

module regfile (
    input wire clk,
    input wire we,
    input wire [3:0] waddr,
    input wire [3:0] raddr1,
    input wire [3:0] raddr2,
    input wire [31:0] wdata,
    output reg [31:0] rdata1,
    output reg [31:0] rdata2
);
    reg [31:0] regs[0:15];
    integer i;
    // Initialize registers to 0
    initial begin
        for (i = 0; i < 16; i = i + 1) regs[i] = 32'h0;
    end
    // Synchronous write (with write-enable)
    always @(posedge clk) begin
        if (we && waddr != 4'h0) begin
            regs[waddr] <= wdata;
        end
    end
    // Asynchronous read
    always @(*) begin
        rdata1 = regs[raddr1];
        rdata2 = regs[raddr2];
    end
endmodule

module simple_cpu (
    input wire clk,
    input wire reset
);
    // Instruction memory (32 x 16-bit words)
    reg [15:0] imem [0:31];
    initial begin
        // Example program (up to 6 instructions):
        // Format: {opcode, rd, rs1, rs2}
        imem[0] = 16'h0123; // ADD  R1 = R2 + R3
        imem[1] = 16'h1511; // SUB  R5 = R1 - R1
        imem[2] = 16'h2651; // AND  R6 = R5 & R1
        imem[3] = 16'h3762; // OR   R7 = R6 | R2
        imem[4] = 16'h4874; // ADD  R8 = R7 + R4
        imem[5] = 16'h5911; // SUB  R9 = R8 - R1
        imem[6] = 16'h0000; // NOP / end
    end

    reg [4:0] PC;
    wire [15:0] instr = imem[PC];

    // Pipeline registers and valid flags
    reg [15:0] IF_EX_instr;
    reg IF_EX_valid;
    reg [3:0] EX_WB_rd;
    reg [31:0] EX_WB_result;
    reg EX_WB_valid;

    // Register file signals
    wire [31:0] rf_rdata1, rf_rdata2;
    regfile regs (
        .clk(clk),
        .we(EX_WB_valid),      // write-back happens when EX_WB_valid
        .waddr(EX_WB_rd),
        .raddr1(IF_EX_instr[7:4]),  // rs1 field of IF/EX instr
        .raddr2(IF_EX_instr[3:0]),  // rs2 field of IF/EX instr
        .wdata(EX_WB_result),
        .rdata1(rf_rdata1),
        .rdata2(rf_rdata2)
    );

    // ALU (combination): compute result based on opcode
    reg [31:0] alu_out;
    reg [3:0] alu_rd;
    always @(*) begin
        case (IF_EX_instr[15:12])
            4'h0: alu_out = rf_rdata1 + rf_rdata2; // ADD
            4'h1: alu_out = rf_rdata1 - rf_rdata2; // SUB
            4'h2: alu_out = rf_rdata1 & rf_rdata2; // AND
            4'h3: alu_out = rf_rdata1 | rf_rdata2; // OR
            default: alu_out = 32'h0;
        endcase
        alu_rd = IF_EX_instr[11:8]; // destination reg index
    end

    parameter NUM_INST = 6;

    // Pipeline control with gating (clock enables via conditional updates)
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            PC <= 0;
            IF_EX_valid <= 1'b0;
            EX_WB_valid <= 1'b0;
        end else begin
            // --- IF stage: fetch and update IF/EX reg only if PC < NUM_INST ---
            if (PC < NUM_INST) begin
                IF_EX_instr <= imem[PC];
                IF_EX_valid <= 1'b1;
                PC <= PC + 1;
            end else begin
                // No new instruction: disable IF/EX (act as clock gating)
                IF_EX_valid <= 1'b0;
            end

            // --- EX stage: update EX/WB reg only if IF_EX was valid ---
            if (IF_EX_valid) begin
                EX_WB_result <= alu_out;
                EX_WB_rd <= alu_rd;
                EX_WB_valid <= 1'b1;
            end else begin
                // No new ALU result: disable EX/WB (clock gating)
                EX_WB_valid <= 1'b0;
            end
        end
    end
endmodule