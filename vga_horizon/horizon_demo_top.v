`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// horizon_demo_top.v   -   stand-alone demo so you can test VGA without the
//                          SPI / orientation modules.  NOT the project top level
//                          this just feeds fake pitch/roll.
//
//   SW[15] = 1 : AUTO  - pitch sweeps +-30 deg, roll sweeps +-45 deg (triangle waves)
//   SW[15] = 0 : MANUAL - all switches off = level
//        SW[5:0]  : pitch, 6-bit two's complement x2 degrees  (-64..+62)
//                   SW[5] is the sign bit.  e.g. 000101 -> +10 deg,  111011 -> -10 deg
//        SW[12:6] : roll,  7-bit two's complement x3 degrees  (-192..+189, saturates at +-180)
//                   SW[12] is the sign bit. e.g. 0001010 -> +30 deg, 1110110 -> -30 deg
//   CPU_RESETN (red button) : reset
// -----------------------------------------------------------------------------
module horizon_demo_top #(
    parameter SWEEP_BITS = 21          // one 1-degree step every 2^21 clocks (~21 ms)
)(
    input  wire        CLK100MHZ,
    input  wire        CPU_RESETN,     // active low
    input  wire [15:0] SW,
    output wire [3:0]  VGA_R,
    output wire [3:0]  VGA_G,
    output wire [3:0]  VGA_B,
    output wire        VGA_HS,
    output wire        VGA_VS
);
    wire reset = ~CPU_RESETN;

    // ---- slow tick generator --------------------------------------------------
    reg [SWEEP_BITS-1:0] tick_cnt = 0;
    reg                  half     = 1'b0;
    always @(posedge CLK100MHZ) tick_cnt <= tick_cnt + 1'b1;
    wire tick_r = &tick_cnt;                    // roll step
    always @(posedge CLK100MHZ) if (tick_r) half <= ~half;
    wire tick_p = tick_r & half;                // pitch steps at half the roll rate

    // ---- auto sweep: triangle waves --------------------------------------------
    reg signed [8:0] roll_a  = 9'sd0;
    reg signed [8:0] pitch_a = 9'sd0;
    reg              roll_up = 1'b1, pitch_up = 1'b1;

    always @(posedge CLK100MHZ) begin
        if (reset) begin
            roll_a <= 9'sd0;  roll_up  <= 1'b1;
            pitch_a <= 9'sd0; pitch_up <= 1'b1;
        end else begin
            if (tick_r) begin
                if (roll_up) begin
                    if (roll_a == 9'sd45) roll_up <= 1'b0; else roll_a <= roll_a + 9'sd1;
                end else begin
                    if (roll_a == -9'sd45) roll_up <= 1'b1; else roll_a <= roll_a - 9'sd1;
                end
            end
            if (tick_p) begin
                if (pitch_up) begin
                    if (pitch_a == 9'sd30) pitch_up <= 1'b0; else pitch_a <= pitch_a + 9'sd1;
                end else begin
                    if (pitch_a == -9'sd30) pitch_up <= 1'b1; else pitch_a <= pitch_a - 9'sd1;
                end
            end
        end
    end

    // ---- manual: switches ------------------------------------------------------
    wire signed [8:0] pitch_m = {SW[5], SW[5], SW[5:0], 1'b0};     // 2 * signed(SW[5:0])
    wire signed [6:0] roll_s  = SW[12:6];
    wire signed [9:0] roll_x3 = roll_s * 3'sd3;
    wire signed [8:0] roll_m  = roll_x3[8:0];

    wire signed [8:0] pitch_sel = SW[15] ? pitch_a : pitch_m;
    wire signed [8:0] roll_sel  = SW[15] ? roll_a  : roll_m;

    // ---- the module under test -------------------------------------------------
    vga_horizon u_horizon (
        .clk(CLK100MHZ), .reset(reset),
        .pitch(pitch_sel), .roll(roll_sel),
        .vga_r(VGA_R), .vga_g(VGA_G), .vga_b(VGA_B),
        .vga_hs(VGA_HS), .vga_vs(VGA_VS)
    );
endmodule
