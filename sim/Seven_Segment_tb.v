`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 12:23:44 AM
// Design Name: 
// Module Name: Seven_Segment_tb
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


module Seven_Segment_tb();

    // inputs to Seven_Segment
    reg                clk;
    reg                rst;
    reg  signed [8:0]  pitch;
    reg  signed [8:0]  roll;

    // outputs from Seven_Segment
    wire [6:0] seg;
    wire [7:0] an;

    // instantiate Seven_Segment
    Seven_Segment uut(
        .clk(clk),
        .rst(rst),
        .pitch(pitch),
        .roll(roll),
        .seg(seg),
        .an(an)
    );

    // 100 MHz clock: period 10 ns
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        // start in reset (2 clock edges is enough)
        rst   = 1;
        pitch = 0;
        roll  = 0;
        #20;
        rst = 0;

        // test 1: pitch -45, roll 12 -> "-045  012"
        pitch = -45;
        roll  = 12;

        // digit 0
        uut.mux.refresh = 19'h00000;
        #30;

        // digit 1
        uut.mux.refresh = 19'h10000;
        #30;

        // digit 2
        uut.mux.refresh = 19'h20000;
        #30;

        // digit 3
        uut.mux.refresh = 19'h30000;
        #30;

        // digit 4
        uut.mux.refresh = 19'h40000;
        #30;

        // digit 5
        uut.mux.refresh = 19'h50000;
        #30;

        // digit 6
        uut.mux.refresh = 19'h60000;
        #30;

        // digit 7
        uut.mux.refresh = 19'h70000;
        #30;

        // test 2: pitch 90, roll -180 -> " 090 -180" (both at their limits)
        pitch = 90;
        roll  = -180;

        // digit 0
        uut.mux.refresh = 19'h00000;
        #30;

        // digit 1
        uut.mux.refresh = 19'h10000;
        #30;

        // digit 2
        uut.mux.refresh = 19'h20000;
        #30;

        // digit 3
        uut.mux.refresh = 19'h30000;
        #30;

        // digit 4
        uut.mux.refresh = 19'h40000;
        #30;

        // digit 5
        uut.mux.refresh = 19'h50000;
        #30;

        // digit 6
        uut.mux.refresh = 19'h60000;
        #30;

        // digit 7
        uut.mux.refresh = 19'h70000;
        #30;

        // test 3: pitch 0, roll 0 -> " 000  000"
        pitch = 0;
        roll  = 0;

        // digit 0
        uut.mux.refresh = 19'h00000;
        #30;

        // digit 1
        uut.mux.refresh = 19'h10000;
        #30;

        // digit 2
        uut.mux.refresh = 19'h20000;
        #30;

        // digit 3
        uut.mux.refresh = 19'h30000;
        #30;

        // digit 4
        uut.mux.refresh = 19'h40000;
        #30;

        // digit 5
        uut.mux.refresh = 19'h50000;
        #30;

        // digit 6
        uut.mux.refresh = 19'h60000;
        #30;

        // digit 7
        uut.mux.refresh = 19'h70000;
        #30;

        // test 4: pitch 120, roll 200 -> "----  ----" (both out of range)
        pitch = 120;
        roll  = 200;

        // digit 0
        uut.mux.refresh = 19'h00000;
        #30;

        // digit 1
        uut.mux.refresh = 19'h10000;
        #30;

        // digit 2
        uut.mux.refresh = 19'h20000;
        #30;

        // digit 3
        uut.mux.refresh = 19'h30000;
        #30;

        // digit 4
        uut.mux.refresh = 19'h40000;
        #30;

        // digit 5
        uut.mux.refresh = 19'h50000;
        #30;

        // digit 6
        uut.mux.refresh = 19'h60000;
        #30;

        // digit 7
        uut.mux.refresh = 19'h70000;
        #30;

        $finish;
    end

endmodule
