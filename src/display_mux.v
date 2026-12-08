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

/* This instantiates the seven segment decoder. It has eight digits but only one set of seven segment wires. 
Display_mux lights one digit at a time. We need this because the Nexys board has 8 digits, and each digit has 7 segments + a decimal point. 
If every digit had its own wires we would need 56 segment wires. However, the board wires all eight digits to the same 7 segment wires. This gives each digit its own on/off switch.*/

module display_mux(
    input  wire        clk, 
    input  wire        rst,
    input  wire [31:0] digits, //32 bit bus from seven_segment and it holds eight 4-bit codes for an
    output wire [6:0]  seg,
    output reg  [7:0]  an //8-bit digit enable (active low); reg because it is assigned inside an always block
);
    //19 bit register that adds 1 on every rising clock edge (so every 10 ns)
    reg [18:0] refresh; 
    always @(posedge clk) begin
        if (rst) refresh <= 0; 
        else     refresh <= refresh + 1'b1; //it counts up from 0 to 524,287 (2^19 -1) then wraps back to 0
    end

    
    wire [2:0] select = refresh[18:16]; //top 3 bits of the counter, grabs these because they change the slowest
    wire [3:0] code = digits[select*4 +: 4]; //digits is the 32- bit bus holding the eight 4-bit codes packed side by side

    //rerun this whenever any input it reads changes with the input being select. so whenevr select moves to a new digit an is recomputed
    always @(*) begin
        an = 8'hFF;
        an[select] = 1'b0;
    end

    //Instantiation of the module to use in this module
    seven_segment_decoder dec(.code(code), .seg(seg));
endmodule
