`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 03:27:35 PM
// Design Name: 
// Module Name: edge_detector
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


module edge_detector(
    input  wire clk,
    input  wire rst,
    input  wire button_debounced,
    output wire button_trigger
);
    reg button_previous;
    always @(posedge clk) begin
        if (rst) button_previous <= 1'b0;
        else     button_previous <= button_debounced;
    end
    assign button_trigger = button_debounced & ~button_previous;
endmodule
