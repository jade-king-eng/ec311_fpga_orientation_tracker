`timescale 1ns / 1ps
// final summary for aishat top:
// horizon_renderer.v - draws the artificial horizon on screen
//
// Uses the current pixel (x,y) and the plane's pitch/roll to figure out
// what color that pixel should be. Rotates the pixel coordinates using
// the sin/cos LUT, then checks if the pixel is sky or ground.
//
// dx = x - 320, dy = y - 240     // center of screen
// v = dy*cos(roll) + dx*sin(roll)
// u = dx*cos(roll) - dy*sin(roll)
// w = v - pitch_px
//
// w < 0  = sky
// w >= 0 = ground
// |w| <= 1 = white horizon line
//
// Pitch ladder: one mark every 10 degrees (32 pixels).
// Uses the rotated coordinates so the marks move with the horizon.
//
// The yellow plane stays fixed in the middle of the screen.
//
// Sign convention:
// pitch > 0 = nose up (horizon moves down)
// roll > 0  = bank right
//
// Inputs:
// pitch and roll are signed 9-bit values in degrees.
// Pitch is limited to +/-90 degrees.
//
// Pipeline (4 stages):
// 1. Center pixel coordinates
// 2. Multiply by sin/cos
// 3. Calculate rotated coordinates
// 4. Figure out pixel color
//
// Sync signals go through the same stages so everything lines up.
// Pitch and roll are only updated at the start of each frame so the
// horizon doesn't jump around halfway through drawing the screen.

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
    // colors (4 bits per channel)
    localparam [11:0] C_SKY    = 12'h4AF;
    localparam [11:0] C_GROUND = 12'h852;
    localparam [11:0] C_WHITE  = 12'hFFF;
    localparam [11:0] C_PLANE  = 12'hFC0;  // yellow plane
    localparam [11:0] C_BLACK  = 12'h000;

    // save pitch/roll once per frame
    wire signed [9:0] sin_c, cos_c;
    trig_lut u_trig (.angle(roll), .sin_q8(sin_c), .cos_q8(cos_c));

    // keep pitch between -90 and +90
    wire signed [8:0] pitch_c = (pitch >  9'sd90) ?  9'sd90 :
                                (pitch < -9'sd90) ? -9'sd90 : pitch;
    wire signed [8:0] pitch_e = INVERT_PITCH ? -pitch_c : pitch_c;

    // convert pitch degrees to pixels (about 3.2 px per degree --- 3.2 px/degree ~ 205/64 = 3.203)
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

    // #1 move origin to center of screen
    reg signed [10:0] dx1, dy1;
    reg               hs1, vs1, vid1;
    always @(posedge clk) if (pix_en) begin
        dx1  <= $signed({1'b0, x}) - 11'sd320;
        dy1  <= $signed({1'b0, y}) - 11'sd240;
        hs1  <= hsync_in;
        vs1  <= vsync_in;
        vid1 <= video_on_in;
    end

    // #2 do the rotation multiplications + draw plane 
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

    // #3 finish rotating the coordinates 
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

    wire signed [12:0] w  = v - pitch_px;            // px below the horizon line (<0 = sky) -- distance from the horizon
    wire signed [12:0] wm = w + 13'sd16;             // rung centres land on wm[4:0] == 16 -- shift to line up ladder marks
    wire signed [7:0]  k  = wm >>> 5;                // rung band: k=-1 -> +10 deg, k=+1 -> -10 deg -- which ladder mark
    wire        [4:0]  wf = wm[4:0];

    wire signed [11:0] au = u[11] ? -u : u;          // |u|

    wire horizon_line = (w >= -13'sd1) && (w <= 13'sd1);

    wire rung_band    = (k != 8'sd0) && (k >= -8'sd9) && (k <= 8'sd9);   // marks within +/-90 degrees
    wire rung_thick   = (wf == 5'd15) || (wf == 5'd16);                  // make marks 2 px thick
    wire [11:0] half_w = k[0] ? 12'd28 : 12'd56;                         // odd k short, even k long (shorter/longer marks)
    wire rung_len     = (au >= 12'sd16) && (au <= $signed(half_w));
    wire ladder       = rung_band & rung_thick & rung_len;

    reg [11:0] colour;
    always @(*) begin
        if (!vid3)                       colour = C_BLACK;     // blanking must be black bc outside display area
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
