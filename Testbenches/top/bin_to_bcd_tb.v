`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 11:30:23 PM
// Design Name: 
// Module Name: bin_to_bcd_tb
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

module bin_to_bcd_tb();

    // input to converter
    reg signed [8:0] value;

    // outputs from converter
    wire       negative;
    wire [3:0] hundreds;
    wire [3:0] tens;
    wire [3:0] ones;
    wire       out_of_range;

    // instantiate bin_to_bcd
    bin_to_bcd #(.MAX_ABS(180)) uut(
        .value(value),
        .negative(negative),
        .hundreds(hundreds),
        .tens(tens),
        .ones(ones),
        .out_of_range(out_of_range)
    );

    initial begin
        // 0 -> not negative, 0 0 0
        value = 0;
        #10;

        // 7 -> 0 0 7 (single digit)
        value = 7;
        #10;

        // 10 -> 0 1 0
        value = 10;
        #10;

        // 45 -> 0 4 5
        value = 45;
        #10;

        // -45 -> negative = 1, 0 4 5
        value = -45;
        #10;

        // 90 -> 0 9 0 (pitch limit)
        value = 90;
        #10;

        // -90 -> negative = 1, 0 9 0
        value = -90;
        #10;

        // 100 -> 1 0 0 (first hundreds digit)
        value = 100;
        #10;

        // 179 -> 1 7 9
        value = 179;
        #10;

        // 180 -> 1 8 0 (roll limit, out_of_range still 0)
        value = 180;
        #10;

        // -180 -> negative = 1, 1 8 0, out_of_range still 0
        value = -180;
        #10;

        // 181 -> 1 8 1, out_of_range = 1
        value = 181;
        #10;

        // -256 -> negative = 1, 2 5 6, out_of_range = 1 (most negative 9-bit value)
        value = -256;
        #10;

        $finish;
    end

endmodule