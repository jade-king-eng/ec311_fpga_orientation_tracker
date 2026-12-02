`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// horizon_renderer.v   -   artificial horizon pixel generator
//
// Given the current pixel (x,y) and the board's pitch/roll, decides the colour of
// that pixel. No trig at run time and no floating point: for every pixel we rotate
// its screen coordinates into the aircraft frame with a sin/cos lookup table, then
// ask "which side of the horizon am I on?".
//
//   dx = x - 320,  dy = y - 240                     (screen centre is the origin)
//   v  =  dy*cos(roll) + dx*sin(roll)               distance "below" the tilted horizon axis
//   u  =  dx*cos(roll) - dy*sin(roll)               distance ALONG the tilted horizon
//   w  =  v - pitch_px                              distance from the horizon line
//   w < 0  -> sky,   w >= 0 -> ground,   |w| <= 1 -> white horizon line
//
// Pitch ladder: a rung every 10 degrees. With 3.2 px per degree, 10 degrees = 32 px,
// so "w mod 32" locates rungs without any divider (just look at the low 5 bits).
// Rungs are measured in the rotated frame (v,u), so they tilt with the horizon.
//
// Fixed aircraft symbol (yellow) is drawn in plain screen coordinates, not rotated.
//
// SIGN CONVENTION (flip with the parameters if your board feels backwards)
//   pitch > 0 : nose up    -> horizon moves DOWN the screen
//   roll  > 0 : bank right -> horizon rotates counter-clockwise (right side up)
//
// INPUT FORMAT (agree on this with Person 2)
//   pitch, roll : signed 9-bit, whole degrees, 0 = level.
//   pitch is clamped to +-90; roll is valid over -180..+180.
//
// PIPELINE (each stage advances on pix_en):
//   in -> s1: dx,dy -> s2: 4 products -> s3: v,u -> s4: colour out   (4 pixels latency)
//   hsync/vsync/video_on are delayed by the same 4 stages so image and sync stay aligned.
//
// pitch/roll are sampled only at frame_tick (start of vertical blanking), so the
// picture never tears mid-frame.
// -----------------------------------------------------------------------------
module horizon_renderer #(
    parameter INVERT_ROLL  = 0,    // 1 = flip roll direction
    parameter INVERT_PITCH = 0     // 1 = flip pitch direction
)(
    input  wire              clk,          // 100 MHz
    input  wire              pix_en,       // 25 MHz pixel enable
    input  wire              frame_tick,   // sample pitch/roll now
    input  wire [9:0]        x,
    input  wire [9:0]        y,
    input  wire              hsync_in,
    input  wire              vsync_in,
    input  wire              video_on_in,
    input  wire signed [8:0] pitch,        // degrees
    input  wire signed [8:0] roll,         // degrees
    output reg  [3:0]        r,
    output reg  [3:0]        g,
    output reg  [3:0]        b,
    output reg               hsync_out,
    output reg               vsync_out
);
    // ---- colours (4 bits per channel on the Nexys4 DDR) ----------------------
    localparam [11:0] C_SKY    = 12'h4AF;
    localparam [11:0] C_GROUND = 12'h852;
    localparam [11:0] C_WHITE  = 12'hFFF;
    localparam [11:0] C_PLANE  = 12'hFC0;  // yellow-orange aircraft symbol
    localparam [11:0] C_BLACK  = 12'h000;

    // ---- per-frame latch of pitch/roll ---------------------------------------
    wire signed [9:0] sin_c, cos_c;
    trig_lut u_trig (.angle(roll), .sin_q8(sin_c), .cos_q8(cos_c));

    // clamp pitch to +-90 degrees
    wire signed [8:0] pitch_c = (pitch >  9'sd90) ?  9'sd90 :
                                (pitch < -9'sd90) ? -9'sd90 : pitch;
    wire signed [8:0] pitch_e = INVERT_PITCH ? -pitch_c : pitch_c;

    // 3.2 px/degree ~ 205/64 = 3.203
    wire signed [18:0] pitch_mul = pitch_e * 10'sd205;

    reg signed [9:0]  sin_r    = 10'sd0;
    reg signed [9:0]  cos_r    = 10'sd256;
    reg signed [12:0] pitch_px = 13'sd0;

    always @(posedge clk) begin
        if (frame_tick) begin
            sin_r    <= INVERT_ROLL ? -sin_c : sin_c;
            cos_r    <= cos_c;
            pitch_px <= pitch_mul >>> 6;
        end
    end

    // ---- stage 1: centre the coordinates -------------------------------------
    reg signed [10:0] dx1, dy1;
    reg               hs1, vs1, vid1;
    always @(posedge clk) if (pix_en) begin
        dx1  <= $signed({1'b0, x}) - 11'sd320;
        dy1  <= $signed({1'b0, y}) - 11'sd240;
        hs1  <= hsync_in;
        vs1  <= vsync_in;
        vid1 <= video_on_in;
    end

    // ---- stage 2: rotation products + fixed aircraft symbol ------------------
    wire signed [10:0] adx = dx1[10] ? -dx1 : dx1;
    wire wing = (adx >= 11'sd64) && (adx <= 11'sd130) && (dy1 >= -11'sd2) && (dy1 <= 11'sd2);
    wire tip  = (adx >= 11'sd62) && (adx <= 11'sd66)  && (dy1 >=  11'sd0) && (dy1 <= 11'sd14);
    wire dot  = (adx <= 11'sd3)  && (dy1 >= -11'sd3)  && (dy1 <= 11'sd3);

    reg signed [20:0] p_dy_cos, p_dx_sin, p_dx_cos, p_dy_sin;
    reg               plane2, hs2, vs2, vid2;
    always @(posedge clk) if (pix_en) begin
        p_dy_cos <= dy1 * cos_r;
        p_dx_sin <= dx1 * sin_r;
        p_dx_cos <= dx1 * cos_r;
        p_dy_sin <= dy1 * sin_r;
        plane2   <= wing | tip | dot;
        hs2  <= hs1;
        vs2  <= vs1;
        vid2 <= vid1;
    end

    // ---- stage 3: rotated coordinates (Q8 -> integer pixels) -----------------
    reg signed [11:0] v, u;
    reg               plane3, hs3, vs3, vid3;
    always @(posedge clk) if (pix_en) begin
        v      <= (p_dy_cos + p_dx_sin) >>> 8;
        u      <= (p_dx_cos - p_dy_sin) >>> 8;
        plane3 <= plane2;
        hs3    <= hs2;
        vs3    <= vs2;
        vid3   <= vid2;
    end

    // ---- stage 4: classify the pixel -----------------------------------------
    wire signed [12:0] w  = v - pitch_px;            // px below the horizon line (<0 = sky)
    wire signed [12:0] wm = w + 13'sd16;             // rung centres land on wm[4:0] == 16
    wire signed [7:0]  k  = wm >>> 5;                // rung band: k=-1 -> +10 deg, k=+1 -> -10 deg
    wire        [4:0]  wf = wm[4:0];

    wire signed [11:0] au = u[11] ? -u : u;          // |u|

    wire horizon_line = (w >= -13'sd1) && (w <= 13'sd1);

    wire rung_band    = (k != 8'sd0) && (k >= -8'sd9) && (k <= 8'sd9);   // up to +-90 deg
    wire rung_thick   = (wf == 5'd15) || (wf == 5'd16);                  // 2 px thick
    wire [11:0] half_w = k[0] ? 12'd28 : 12'd56;                         // odd k short, even k long
    wire rung_len     = (au >= 12'sd16) && (au <= $signed(half_w));
    wire ladder       = rung_band & rung_thick & rung_len;

    reg [11:0] colour;
    always @(*) begin
        if (!vid3)                       colour = C_BLACK;     // blanking must be black
        else if (plane3)                 colour = C_PLANE;
        else if (horizon_line | ladder)  colour = C_WHITE;
        else if (w < 0)                  colour = C_SKY;
        else                             colour = C_GROUND;
    end

    always @(posedge clk) if (pix_en) begin
        {r, g, b} <= colour;
        hsync_out <= hs3;
        vsync_out <= vs3;
    end

    initial begin
        hsync_out = 1'b1;
        vsync_out = 1'b1;
        {r, g, b} = 12'h000;
    end
endmodule
