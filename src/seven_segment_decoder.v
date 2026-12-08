`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 10:53:04 PM
// Design Name: 
// Module Name: seven_segment_decoder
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


/* This module turns a 4-bit digit code into the 7-bit pattern that lights the right segments. 
A case statement acts as a lookup table, and the output changes whenever "code" changes." 
Each bit of seg if one segment, in the order of seg[6:0] = G,F,E,D,C,B,A. The outputs are active low
so 0 turns a segment on and 1 turns it off. */

module seven_segment_decoder(
    input  wire [3:0] code, 
    output reg  [6:0] seg 
);
    always @(*) begin
        case (code)
            4'd0:  seg = 7'b1000000; //only G is 1, so the middle one is off and the rest are on; showing a 0
            4'd1:  seg = 7'b1111001;
            4'd2:  seg = 7'b0100100;
            4'd3:  seg = 7'b0110000;
            4'd4:  seg = 7'b0011001;
            4'd5:  seg = 7'b0010010;
            4'd6:  seg = 7'b0000010;
            4'd7:  seg = 7'b1111000;
            4'd8:  seg = 7'b0000000;
            4'd9:  seg = 7'b0010000;
            4'd10: seg = 7'b0111111; // only shows a dash since G is on
            default: seg = 7'b1111111; // all off, so blank
        endcase
    end
endmodule