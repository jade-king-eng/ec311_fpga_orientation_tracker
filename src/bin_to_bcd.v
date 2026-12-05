`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 11:14:01 PM
// Design Name: 
// Module Name: bin_to_bcd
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


module bin_to_bcd #(
    parameter MAX_ABS = 180
)(
    input  wire signed [8:0] value,
    output wire        negative,
    output wire [3:0]  hundreds,
    output wire [3:0]  tens,
    output wire [3:0]  ones,
    output wire        out_of_range
);
    // Absolute value, using bitwise NOT + 1 (two's complement negation)
    reg [8:0] mag;
    always @(*) begin
        if (value[8])
            mag = ~value + 9'd1;   // negative: flip bits, add 1
        else
            mag = value[8:0];      // non-negative: pass through
    end

    // Double dabble
    reg [20:0] shift; // {BCD[11:0], binary[8:0]}
    integer i;
    always @(*) begin
        shift = 21'd0;
        shift[8:0] = mag;
        for (i = 0; i < 9; i = i + 1) begin
            if (shift[20:17] >= 5) shift[20:17] = shift[20:17] + 4'd3;
            if (shift[16:13] >= 5) shift[16:13] = shift[16:13] + 4'd3;
            if (shift[12:9]  >= 5) shift[12:9]  = shift[12:9]  + 4'd3;
            shift = shift << 1;
        end
    end

    assign hundreds     = shift[20:17];
    assign tens         = shift[16:13];
    assign ones         = shift[12:9];
    assign negative     = value[8] & (mag != 0);
    assign out_of_range = (mag > MAX_ABS);
    
endmodule
