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

/*detecting the rising edge of a signal, so it detects the moment the button changes from 0 to 1.
the button is released and then current =0, previous =0, trigger -0, 
now button is pressed and debounced: current =1; previous =0; trigger =1
now we go to the next clock cycle: current =1; previous =1; trigger =0
now the button stays held: current =1, previous =1, trigger stays at 0 */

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
