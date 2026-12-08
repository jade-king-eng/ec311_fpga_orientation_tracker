`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 04:01:03 PM
// Design Name: 
// Module Name: top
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


/* 1. The accelerometer (ADXL362) measures acceleration along the X, Y, and Z axes.
2. The SPI controller communicates with the accelerometer and retrieves those measurements.
3. The orientation-processing module takes the sensor readings and performs the calculations to determine the board's pitch and roll.
4. The results go to two displays:
- The seven-segment display shows the actual numerical pitch and roll angles.
- The VGA display shows a visual representation of the board's orientation through an artificial horizon.
5. The zero button allows you to reset the reference angles. The debouncer cleans up the button signal, and the edge detector makes sure the zeroing action happens once per press.
6. The reset button resets the system, while the debug LEDs help monitor sensor errors, button activity, and incoming sensor samples. */

module top(
    input  wire        clk,        // 100 MHz
    input  wire        btnc,       // zero button
    input  wire        btnd,       // reset button

    // ADXL362 accelerometer
    input  wire        acl_miso,
    output wire        acl_mosi,
    output wire        acl_sclk,
    output wire        acl_csn,

    // 7-segment display
    output wire [6:0]  seg,
    output wire [7:0]  an,
    output wire        dp,

    // VGA
    output wire [3:0]  vga_r,
    output wire [3:0]  vga_g,
    output wire [3:0]  vga_b,
    output wire        vga_hs,
    output wire        vga_vs,

    // debug LEDs
    output wire [2:0]  led
);

    // ---------------- reset: BTND (synchronized) OR short power-on reset ----------------
    reg rst_s0 = 1'b0, rst_s1 = 1'b0;
    always @(posedge clk) begin
        rst_s0 <= btnd;
        rst_s1 <= rst_s0;
    end

    reg [15:0] por_cnt = 16'd0;
    wire por_active = ~&por_cnt;
    always @(posedge clk) if (por_active) por_cnt <= por_cnt + 1'b1;

    wire rst = rst_s1 | por_active;

    // ---------------- zero button: debounce, then one-clock pulse ----------------
    wire zero_level, zero_pulse;

    debouncer db_zero(
        .clk(clk),
        .rst(rst),
        .button(btnc),
        .debounced_button(zero_level)
    );

    edge_detector ed_zero(
        .clk(clk),
        .rst(rst),
        .button_debounced(zero_level),
        .button_trigger(zero_pulse)
    );

    // ---------------- Jade: accelerometer SPI ----------------
    wire signed [15:0] x_data, y_data, z_data;   // 12-bit readings, sign-extended
    wire               data_valid;               // one-clock pulse per X/Y/Z sample
    wire               sensor_error;

    adxl362_spi u_spi(
        .clk(clk),
        .reset(rst),
        .spi_miso(acl_miso),
        .spi_mosi(acl_mosi),
        .spi_sclk(acl_sclk),
        .spi_cs_n(acl_csn),
        .x_data(x_data),
        .y_data(y_data),
        .z_data(z_data),
        .data_valid(data_valid),
        .sensor_error(sensor_error)
    );

    // ---------------- Jason: orientation processing ----------------
    // His module takes 12-bit inputs. The sensor already sign-extends to 16 bits,
    // so the low 12 bits are the real signed value.
    wire signed [8:0] pitch, roll;

    orientation_processing u_orient(
        .clk(clk),
        .reset(rst),
        .sample_valid(data_valid),
        .zero_pulse(zero_pulse),
        .accel_x(x_data[11:0]),
        .accel_y(y_data[11:0]),
        .accel_z(z_data[11:0]),
        .pitch(pitch),
        .roll(roll)
    );

    // ---------------- Aishat: 7-segment display ----------------
    Seven_Segment u_seven(
        .clk(clk),
        .rst(rst),
        .pitch(pitch),
        .roll(roll),
        .seg(seg),
        .an(an)
    );
    assign dp = 1'b1;   // decimal point off (active low)

    // ---------------- Mairead: VGA artificial horizon ----------------
    vga_horizon u_horizon(
        .clk(clk),
        .reset(rst),
        .pitch(pitch),
        .roll(roll),
        .vga_r(vga_r),
        .vga_g(vga_g),
        .vga_b(vga_b),
        .vga_hs(vga_hs),
        .vga_vs(vga_vs)
    );

    // ---------------- debug LEDs ----------------
    reg sample_toggle = 1'b0;
    always @(posedge clk) begin
        if (rst) sample_toggle <= 1'b0;
        else if (data_valid) sample_toggle <= ~sample_toggle;
    end

    assign led[0] = sensor_error;
    assign led[1] = zero_level;
    assign led[2] = sample_toggle;

endmodule
