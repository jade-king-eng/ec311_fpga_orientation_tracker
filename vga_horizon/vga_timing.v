`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// vga_timing.v   -   VGA 640x480 @ 60 Hz timing generator
//
// Runs on the 100 MHz board clock and makes a 25 MHz pixel *enable* (pix_en)
// instead of a separate clock. Every register that works at pixel rate in the
// design is written under "if (pix_en)", so there is only one clock domain.
//
// Timing (pixel clocks / lines)         visible  front  sync  back  total
//   horizontal                            640      16     96    48    800
//   vertical                              480      10      2    33    525
// Both sync pulses are active LOW.
//
// x/y are the counters. They are only meaningful while video_on = 1; outside the
// visible area they keep counting through the porches and sync (x up to 799).
//
// frame_tick : single-cycle pulse at the start of vertical blanking. Use it to
//              sample new pitch/roll once per frame, which avoids tearing.
// -----------------------------------------------------------------------------
module vga_timing #(
    parameter H_VIS  = 640,
    parameter H_FP   = 16,
    parameter H_SYNC = 96,
    parameter H_BP   = 48,
    parameter V_VIS  = 480,
    parameter V_FP   = 10,
    parameter V_SYNC = 2,
    parameter V_BP   = 33
)(
    input  wire       clk,        // 100 MHz
    input  wire       reset,      // active high, synchronous
    output wire       pix_en,     // high 1 cycle in 4  -> 25 MHz pixel rate
    output wire [9:0] x,
    output wire [9:0] y,
    output wire       hsync,      // active low
    output wire       vsync,      // active low
    output wire       video_on,
    output wire       frame_tick
);
    localparam H_TOTAL = H_VIS + H_FP + H_SYNC + H_BP;   // 800
    localparam V_TOTAL = V_VIS + V_FP + V_SYNC + V_BP;   // 525

    // ---- divide-by-4 pixel enable -------------------------------------------
    reg [1:0] div = 2'd0;
    always @(posedge clk) begin
        if (reset) div <= 2'd0;
        else       div <= div + 2'd1;
    end
    assign pix_en = (div == 2'd3);

    // ---- pixel / line counters ----------------------------------------------
    reg [9:0] hcnt = 10'd0;
    reg [9:0] vcnt = 10'd0;
    always @(posedge clk) begin
        if (reset) begin
            hcnt <= 10'd0;
            vcnt <= 10'd0;
        end else if (pix_en) begin
            if (hcnt == H_TOTAL - 1) begin
                hcnt <= 10'd0;
                if (vcnt == V_TOTAL - 1) vcnt <= 10'd0;
                else                     vcnt <= vcnt + 10'd1;
            end else begin
                hcnt <= hcnt + 10'd1;
            end
        end
    end

    assign x = hcnt;
    assign y = vcnt;

    assign video_on = (hcnt < H_VIS) && (vcnt < V_VIS);
    assign hsync    = ~((hcnt >= H_VIS + H_FP) && (hcnt < H_VIS + H_FP + H_SYNC));
    assign vsync    = ~((vcnt >= V_VIS + V_FP) && (vcnt < V_VIS + V_FP + V_SYNC));

    assign frame_tick = pix_en && (hcnt == 10'd0) && (vcnt == V_VIS);
endmodule
