`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 30.10.2025 11:58:28
// Design Name: 
// Module Name: tbv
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


// Testbench to exercise the pipeline CPU
module tb_simple_cpu();
    reg clk = 0;
    reg reset;
    simple_cpu cpu (.clk(clk), .reset(reset));

    initial begin
        $dumpfile("cpu.vcd");
        $dumpvars(0, tb_simple_cpu);
        // Initialize reset and run clock
        reset = 1;
        #2;
        reset = 0;
        // Run for enough cycles to process all instructions
        #100;
        $finish;
    end

    // Clock generation
    always #1 clk = ~clk;
endmodule