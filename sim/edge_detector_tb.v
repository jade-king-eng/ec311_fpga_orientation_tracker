`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 03:28:23 PM
// Design Name: 
// Module Name: edge_detector_tb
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


module edge_detector_tb();

    // inputs
    reg clk;
    reg rst;
    reg button_debounced;

    // output
    wire button_trigger;

    // instantiate edge_detector
    edge_detector uut(
        .clk(clk),
        .rst(rst),
        .button_debounced(button_debounced),
        .button_trigger(button_trigger)
    );

    // 100 MHz clock: period 10 ns
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        // start in reset
        rst              = 1;
        button_debounced = 0;
        repeat (2) @(posedge clk);
        rst <= 0;
        repeat (2) @(posedge clk);

        // test 1: input stays high for 5 clocks -> only ONE clock of trigger
        button_debounced <= 1;
        repeat (5) @(posedge clk);
        button_debounced <= 0;
        repeat (3) @(posedge clk);

        // test 2: input high for exactly 1 clock -> one clock of trigger
        button_debounced <= 1;
        @(posedge clk);
        button_debounced <= 0;
        repeat (3) @(posedge clk);

        // test 3: two presses with only 1 clock between them -> two triggers
        button_debounced <= 1;
        repeat (3) @(posedge clk);
        button_debounced <= 0;
        @(posedge clk);
        button_debounced <= 1;
        repeat (3) @(posedge clk);
        button_debounced <= 0;
        repeat (3) @(posedge clk);

        $finish;
    end

endmodule
