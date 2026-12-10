`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 11:02:14 PM
// Design Name: 
// Module Name: seven_segment_decoder_tb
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

module seven_segment_decoder_tb();

    // input to decoder 
    reg [3:0] code;

    // output from decoder
    wire [6:0] seg;

    // instantiate seven segment decoder
    seven_segment_decoder uut(
        .code(code),
        .seg(seg)
    );

    initial begin
        // test 0 - display 0
        code = 4'd0;
        #10;

        // test 1 - display 1
        code = 4'd1;
        #10;

        // test 2 - display 2
        code = 4'd2;
        #10;

        // test 3 - display 3
        code = 4'd3;
        #10;

        // test 4 - display 4
        code = 4'd4;
        #10;

        // test 5 - display 5
        code = 4'd5;
        #10;

        // test 6 - display 6
        code = 4'd6;
        #10;

        // test 7 - display 7
        code = 4'd7;
        #10;

        // test 8 - display 8 (new)
        code = 4'd8;
        #10;

        // test 9 - display 9 (new)
        code = 4'd9;
        #10;

        // test 10 - display dash, only middle segment g on (new)
        code = 4'd10;
        #10;

        // test 11 - unused code, should be blank
        code = 4'd11;
        #10;

        // test 15 - blank, all segments off (new)
        code = 4'd15;
        #10;

        $finish;
    end

endmodule