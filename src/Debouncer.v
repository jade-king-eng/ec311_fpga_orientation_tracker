`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 03:15:01 PM
// Design Name: 
// Module Name: Debouncer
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

module debouncer #(
    parameter DEBOUNCE_CYCLES = 1_000_000   // 10 ms at 100 MHz
)(
    input  clk,
    input  rst,
    input  button,
    output reg debounced_button
);
    reg sync0, sync1;
    always @(posedge clk) begin
        sync0 <= button;
        sync1 <= sync0;
    end

    reg [19:0] counter;
    always @(posedge clk) begin
        if (rst) begin
            counter <= 0;
            debounced_button <= 0;
        end else if (sync1) begin
            if (counter < DEBOUNCE_CYCLES)
                counter <= counter + 1'b1;
            else
                debounced_button <= 1'b1;
        end else begin
            counter <= 0;
            debounced_button <= 0;
        end
    end
endmodule