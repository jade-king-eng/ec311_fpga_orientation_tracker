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

/* takes a signed binary number (for the pitch or roll angle) and converts it into three decimal digits: hundreds tens and ones. 
it then finds the magnitude, converts the binary to decimal digits via double dabble and then identifies the sign and checks the range. this 
module is not displaying anything, only does the "math" then seven segment uses this to display */

//the # allows us instantiate the paramater in another module to be defined as something else so like here it is 180, but by putting the # it can be 250 in another module. a flexible paramter that can override a past value.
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
        for (i = 0; i < 9; i = i + 1) begin //repeats the conversion process 9 times, once for each input bit 
            if (shift[20:17] >= 5) shift[20:17] = shift[20:17] + 4'd3; // If the hundreds BCD digit is 5 or greater, add 3 before shifting
            if (shift[16:13] >= 5) shift[16:13] = shift[16:13] + 4'd3;  // If the tens BCD digit is 5 or greater, add 3 before shifting
            if (shift[12:9]  >= 5) shift[12:9]  = shift[12:9]  + 4'd3; // If the ones BCD digit is 5 or greater, add 3 before shifting
            shift = shift << 1; // Shift the entire register left by 1 to move the next binary bit into the BCD section
        end
    end

    //asigning the converted digits to the outputs of the bin_to_bcd module which will be used by the display
    assign hundreds     = shift[20:17];
    assign tens         = shift[16:13];
    assign ones         = shift[12:9];
    assign negative     = value[8] & (mag != 0);
    assign out_of_range = (mag > MAX_ABS);
    
endmodule
