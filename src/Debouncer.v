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
/* makes sure that a button press is registered reliably instead of reacting to every tiny electical 
fluctuation. essentially, the button has to be held for 10 ms because 1/100 Mhz = 10 ns per clock cycle and then that * 1,000,000 cycles is 10ms.*/



module debouncer #(
    parameter DEBOUNCE_CYCLES = 1_000_000   // 10 ms at 100 MHz --> correponds to the clock cycle of FPGA
)(
    input  clk,
    input  rst,
    input  button,
    output reg debounced_button //output the other modules use after the debouncer has cleaned up the raw button signal
);
    reg sync0, sync1; //internal registers that synchronize the signal
    always @(posedge clk) begin
        sync0 <= button;
        sync1 <= sync0;
    end

    reg [19:0] counter; //declares the counter
    
    //this part of the code determines when a button press is officially registered
    always @(posedge clk) begin
        if (rst) begin // if rst is high the counter and debounced go back to zero, clearing the buttons stored state
            counter <= 0;
            debounced_button <= 0;
        end else if (sync1) begin //checks if the button signal has stayed high long enough
            if (counter < DEBOUNCE_CYCLES)
                counter <= counter + 1'b1;
            else //once the button becomes high the FPGA recognizes the button press
                debounced_button <= 1'b1;
        end else begin //when sync 1 is low, the button is no longer detected as pressed
            counter <= 0;
            debounced_button <= 0;
        end
    end
endmodule