`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 09:40:01 PM
// Design Name: 
// Module Name: Seven_Segment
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

//this module is converting the pitch and roll to digits and pick which digit codes go where than passes it to the mux 

module Seven_Segment(
    input wire clk, //100Mhx clock
    input wire rst, //active high reset
    
    input wire signed [8:0] pitch, 
    input wire signed [8:0] roll, //9-bit signed whole degree values from Jason
    
    output wire [6:0] seg, //7 segment wires of the display CA, CB, CC... C for cathode, 7 bits since 7 segments
    output wire [7:0] an //saying which digit can be on and giving 8 bits to it since 8 digits
   );
   
    localparam DASH = 4'd10, BLANK = 4'd15; //dash is 1010, blank is 1111. used to display the "first digit" for the pitch and roll values. either "-" or 0 for a positive number
    
    wire p_neg, p_oor, r_neg, r_oor;
    wire [3:0] p_h, p_t, p_o, r_h, r_t, r_o;
    
    //this part of the code converts pitch into a sign flag (p_neg) and three digits (p_h, P_t, p_o), then it checks if the magnitude exceeds 90 and reports that as p_oor.
    bin_to_bcd #(.MAX_ABS(90))  p_bcd(.value(pitch), .negative(p_neg), .hundreds(p_h), // 
                                      .tens(p_t), .ones(p_o), .out_of_range(p_oor));
    bin_to_bcd #(.MAX_ABS(180)) r_bcd(.value(roll),  .negative(r_neg), .hundreds(r_h),
                                      .tens(r_t), .ones(r_o), .out_of_range(r_oor));
    
    //chooses what each of the 4 digits show than passes it onto the mux 
    reg [15:0] p_digits; //for pitch
    always @(*) begin
        if (p_oor)
            p_digits = {DASH, DASH, DASH, DASH};
        else if (p_neg)
            p_digits = {DASH, p_h, p_t, p_o};
        else
            p_digits = {BLANK, p_h, p_t, p_o};
    end
    //chooses which of the 4 digits to show for roll
    reg [15:0] r_digits;
    always @(*) begin
        if (r_oor)
            r_digits = {DASH, DASH, DASH, DASH}; //if the digits are out of range it shows dashes
        else if (r_neg)
            r_digits = {DASH, r_h, r_t, r_o}; //if the digits are negative it shows a dash and then the digits
        else
            r_digits = {BLANK, r_h, r_t, r_o}; //if positive, it shows no dash and the rest of the digits
    end
    
    display_mux mux(.clk(clk), .rst(rst), .digits({p_digits, r_digits}), .seg(seg), .an(an) //instantiating the variables from display_mux into seven segment display
    );
    
endmodule