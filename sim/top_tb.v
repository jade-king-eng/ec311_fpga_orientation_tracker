`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 04:02:03 PM
// Design Name: 
// Module Name: top_tb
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


module top_tb();

    // ---------------- inputs to top ----------------
    reg  clk;
    reg  btnc;
    reg  btnd;
    wire acl_miso;           // driven by the sensor model below

    // ---------------- outputs from top ----------------
    wire        acl_mosi, acl_sclk, acl_csn;
    wire [6:0]  seg;
    wire [7:0]  an;
    wire        dp;
    wire [3:0]  vga_r, vga_g, vga_b;
    wire        vga_hs, vga_vs;
    wire [2:0]  led;

    // ---------------- shorten the slow parts (simulation only) ----------------
    defparam uut.u_spi.STARTUP_CYCLES    = 100;
    defparam uut.u_spi.RESET_CYCLES      = 100;
    defparam uut.u_spi.SETTLE_CYCLES     = 100;
    defparam uut.u_spi.POLL_CYCLES       = 100;
    defparam uut.db_zero.DEBOUNCE_CYCLES = 10;
    defparam uut.u_orient.FILTER_SHIFT   = 0;

    // ---------------- device under test ----------------
    top uut(
        .clk(clk),
        .btnc(btnc),
        .btnd(btnd),
        .acl_miso(acl_miso),
        .acl_mosi(acl_mosi),
        .acl_sclk(acl_sclk),
        .acl_csn(acl_csn),
        .seg(seg),
        .an(an),
        .dp(dp),
        .vga_r(vga_r),
        .vga_g(vga_g),
        .vga_b(vga_b),
        .vga_hs(vga_hs),
        .vga_vs(vga_vs),
        .led(led)
    );

    // 100 MHz clock: period 10 ns
    initial clk = 0;
    always #5 clk = ~clk;

    // ---------------- ADXL362 sensor model ----------------
    // Readings in mg (1000 = 1 g), 12-bit signed. Change these to tilt the "board".
    reg signed [11:0] sx, sy, sz;

    // Value the sensor returns for a register address
    function [7:0] rd;
        input [7:0] a;
        begin
            case (a)
                8'h00: rd = 8'hAD;                       // device ID
                8'h01: rd = 8'h1D;
                8'h02: rd = 8'hF2;
                8'h0B: rd = 8'h41;                       // AWAKE and DATA_READY
                8'h0E: rd = sx[7:0];                     // XDATA_L
                8'h0F: rd = {{4{sx[11]}}, sx[11:8]};     // XDATA_H (sign extended)
                8'h10: rd = sy[7:0];
                8'h11: rd = {{4{sy[11]}}, sy[11:8]};
                8'h12: rd = sz[7:0];
                8'h13: rd = {{4{sz[11]}}, sz[11:8]};
                default: rd = 8'h00;
            endcase
        end
    endfunction

    reg [7:0] s_cmd, s_addr, s_sr, s_byte;
    integer   s_bits, s_k;
    reg       s_miso;
    assign acl_miso = s_miso;
    initial s_miso = 0;

    // new transaction: chip select falls
    always @(negedge acl_csn) begin
        s_bits = 0;
        s_sr   = 0;
        s_cmd  = 0;
        s_addr = 0;
        s_miso = 0;
    end

    // SPI mode 0: sensor samples MOSI on the rising edge of SCLK
    // (register writes are accepted and ignored, only reads return data)
    always @(posedge acl_sclk) begin
        if (!acl_csn) begin
            s_sr   = {s_sr[6:0], acl_mosi};
            s_bits = s_bits + 1;
            if (s_bits == 8)  s_cmd  = s_sr;    // 0x0A write or 0x0B read
            if (s_bits == 16) s_addr = s_sr;    // register address
        end
    end

    // sensor changes MISO on the falling edge, starting after the address byte
    always @(negedge acl_sclk) begin
        if (!acl_csn) begin
            if (s_cmd == 8'h0B && s_bits >= 16) begin
                s_k    = s_bits - 16;                    // index of next data bit
                s_byte = rd(s_addr + (s_k / 8));         // auto-increment address
                s_miso = s_byte[7 - (s_k % 8)];
            end else begin
                s_miso = 0;
            end
        end
    end

    // ---------------- stimulus ----------------
    initial begin
        btnc = 0;
        btnd = 0;
        sx   = 0;
        sy   = 0;
        sz   = 1000;

        // skip the 0.65 ms power-on reset counter in top
        #10;
        uut.por_cnt = 16'hFFF0;

        // phase 1: board level (startup takes ~60 us, then samples arrive)
        #200_000;
        if (led[0] !== 1'b0)
            $fatal(1, "Accelerometer fault with AWAKE and DATA_READY set");

        // phase 2: pitch up about 30 degrees
        sx = 500;
        sy = 0;
        sz = 866;
        #150_000;

        // phase 3: press zero while tilted -> pitch and roll read 0
        btnc = 1;
        #500;
        btnc = 0;
        #150_000;

        // phase 4: back to level -> pitch about -30 (relative to the zero point)
        sx = 0;
        sy = 0;
        sz = 1000;
        #150_000;

        // phase 5: press zero at level -> 0, 0
        btnc = 1;
        #500;
        btnc = 0;
        #150_000;

        // phase 6: roll right about 45 degrees
        sx = 0;
        sy = 707;
        sz = 707;
        #150_000;

        // phase 7: nose straight up -> pitch 90
        sx = 1000;
        sy = 0;
        sz = 0;
        #150_000;

        $finish;
    end

endmodule
