`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 11:54:10 PM
// Design Name: 
// Module Name: display_mux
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

module display_mux(

    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] digits, //32 bit bus from seven_segment and it holds eight 4-bit codes for an
    output wire [6:0]  seg,
    output reg  [7:0]  an
);
    reg [18:0] refresh; //19 bit counter that adds 1 on every clock tick
    always @(posedge clk) begin
        if (rst) refresh <= 0; 
        else     refresh <= refresh + 1'b1; //it counts up from 0 to 524,287 (2^19 -1) then wraps back to 0
    end

    wire [2:0] select = refresh[18:16]; //top 3 bits of the counter
    wire [3:0] code = digits[select*4 +: 4];

    always @(*) begin
        an = 8'hFF;
        an[select] = 1'b0;
    end

    seven_segment_decoder dec(.code(code), .seg(seg));
endmodule
