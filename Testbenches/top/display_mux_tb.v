`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 12:02:11 AM
// Design Name: 
// Module Name: display_mux_tb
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


module display_mux_tb();

    // inputs to mux
    reg         clk;
    reg         rst;
    reg  [31:0] digits;

    // outputs from mux
    wire [6:0]  seg;
    wire [7:0]  an;

    // instantiate display_mux
    display_mux uut(
        .clk(clk),
        .rst(rst),
        .digits(digits),
        .seg(seg),
        .an(an)
    );

    // 100 MHz clock: period 10 ns
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        // start in reset
        rst    = 1;
        digits = 32'hA045_F012;   // -045 (pitch) and  012 (roll)
        #50;
        rst = 0;

        // first number: -045 and 012
        // digit 0
        uut.refresh = 19'h00000;
        #50;

        // digit 1
        uut.refresh = 19'h10000;
        #50;

        // digit 2
        uut.refresh = 19'h20000;
        #50;

        // digit 3
        uut.refresh = 19'h30000;
        #50;

        // digit 4
        uut.refresh = 19'h40000;
        #50;

        // digit 5
        uut.refresh = 19'h50000;
        #50;

        // digit 6
        uut.refresh = 19'h60000;
        #50;

        // digit 7
        uut.refresh = 19'h70000;
        #50;

        // new digits: 090 and -180
        digits = 32'hF090_A180;

        // second number
        // digit 0
        uut.refresh = 19'h00000;
        #50;

        // digit 1
        uut.refresh = 19'h10000;
        #50;

        // digit 2
        uut.refresh = 19'h20000;
        #50;

        // digit 3
        uut.refresh = 19'h30000;
        #50;

        // digit 4
        uut.refresh = 19'h40000;
        #50;

        // digit 5
        uut.refresh = 19'h50000;
        #50;

        // digit 6
        uut.refresh = 19'h60000;
        #50;

        // digit 7
        uut.refresh = 19'h70000;
        #50;

        $finish;
    end

endmodule