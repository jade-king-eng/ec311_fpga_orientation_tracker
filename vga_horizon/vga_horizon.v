`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// vga_horizon.v  
//
// Accepts pitch and roll, drives the Nexys4 DDR VGA connector with an artificial
// horizon (640x480 @ 60 Hz, 25 MHz pixel rate derived from the 100 MHz clock).
//
//   clk    : 100 MHz board clock
//   reset  : active high
//   pitch  : signed 9-bit whole degrees, 0 = level, +ve = nose up   (clamped to +-90)
//   roll   : signed 9-bit whole degrees, 0 = level, +ve = bank right (-180..+180)
//
// Integration Aishat : instantiate this once in the top level and connect
// vga_r/g/b/hs/vs to the VGA pins in the constraints file.
// -----------------------------------------------------------------------------
module vga_horizon #(
    parameter INVERT_ROLL  = 0,
    parameter INVERT_PITCH = 0
)(
    input  wire              clk,
    input  wire              reset,
    input  wire signed [8:0] pitch,
    input  wire signed [8:0] roll,
    output wire [3:0]        vga_r,
    output wire [3:0]        vga_g,
    output wire [3:0]        vga_b,
    output wire              vga_hs,
    output wire              vga_vs
);
    wire        pix_en, hsync_t, vsync_t, video_on, frame_tick;
    wire [9:0]  x, y;

    vga_timing u_timing (
        .clk(clk), .reset(reset),
        .pix_en(pix_en), .x(x), .y(y),
        .hsync(hsync_t), .vsync(vsync_t),
        .video_on(video_on), .frame_tick(frame_tick)
    );

    horizon_renderer #(
        .INVERT_ROLL(INVERT_ROLL),
        .INVERT_PITCH(INVERT_PITCH)
    ) u_render (
        .clk(clk), .pix_en(pix_en), .frame_tick(frame_tick),
        .x(x), .y(y),
        .hsync_in(hsync_t), .vsync_in(vsync_t), .video_on_in(video_on),
        .pitch(pitch), .roll(roll),
        .r(vga_r), .g(vga_g), .b(vga_b),
        .hsync_out(vga_hs), .vsync_out(vga_vs)
    );
endmodule
