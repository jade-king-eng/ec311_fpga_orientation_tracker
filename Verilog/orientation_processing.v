`timescale 1ns / 1ps

module orientation_processing #(
    parameter signed [11:0] X_OFFSET = 12'sd0,
    parameter signed [11:0] Y_OFFSET = 12'sd0,
    parameter signed [11:0] Z_OFFSET = 12'sd0,
    parameter integer FILTER_SHIFT = 2  // 2 gives 1/4 weight to each new sample
)(
    input  wire clk,
    input  wire reset,
    input  wire sample_valid,             // one pulse per complete X/Y/Z sample
    input  wire zero_pulse,               // one debounced pulse from the controls
    input  wire signed [11:0] accel_x,
    input  wire signed [11:0] accel_y,
    input  wire signed [11:0] accel_z,
    output reg  signed [8:0] pitch,
    output reg  signed [8:0] roll
);
    // Map sensor axes so that +Z is up at level, +X increases nose-up pitch,
    // and +Y increases right-bank roll. Check signs on the actual board.
    // Keep four fractional bits in the low-pass filter.
    wire signed [16:0] x_sample = ($signed({{5{accel_x[11]}}, accel_x}) - X_OFFSET) <<< 4;
    wire signed [16:0] y_sample = ($signed({{5{accel_y[11]}}, accel_y}) - Y_OFFSET) <<< 4;
    wire signed [16:0] z_sample = ($signed({{5{accel_z[11]}}, accel_z}) - Z_OFFSET) <<< 4;

    reg signed [16:0] x_filtered, y_filtered, z_filtered;
    reg have_sample;
    reg filtered_valid;

    function signed [16:0] low_pass;
        input signed [16:0] sample;
        input signed [16:0] previous;
        reg signed [17:0] difference;
        begin
            difference = $signed({sample[16], sample}) - $signed({previous[16], previous});
            low_pass = previous + (difference >>> FILTER_SHIFT);
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            have_sample <= 1'b0;
            filtered_valid <= 1'b0;
            x_filtered <= 0;
            y_filtered <= 0;
            z_filtered <= 0;
        end else begin
            filtered_valid <= sample_valid;
            if (sample_valid) begin
                x_filtered <= have_sample ? low_pass(x_sample, x_filtered) : x_sample;
                y_filtered <= have_sample ? low_pass(y_sample, y_filtered) : y_sample;
                z_filtered <= have_sample ? low_pass(z_sample, z_filtered) : z_sample;
                have_sample <= 1'b1;
            end
        end
    end

    // Unsigned integer square root, two input bits per iteration.
    function [17:0] integer_sqrt;
        input [33:0] value;
        integer i;
        reg [35:0] remainder, trial;
        reg [17:0] root;
        begin
            remainder = 0;
            root = 0;
            for (i = 16; i >= 0; i = i - 1) begin
                remainder = (remainder << 2) | {34'd0, value[2*i +: 2]};
                trial = ({18'd0, root} << 2) | 36'd1;
                root = root << 1;
                if (remainder >= trial) begin
                    remainder = remainder - trial;
                    root[0] = 1'b1;
                end
            end
            integer_sqrt = root;
        end
    endfunction

    // Approximate atan2 in degrees. Reduce to the first octant, where
    // atan(r) is approximated by r * (45 + 16 * (1 - r)), then restore
    // the quadrant. The ratio uses eight fractional bits.
    function signed [8:0] angle_degrees;
        input signed [18:0] vertical;
        input signed [18:0] horizontal;
        reg [18:0] abs_v, abs_h, smaller, larger;
        reg [31:0] ratio, estimate;
        reg signed [8:0] degrees;
        begin
            abs_v = vertical < 0 ? -vertical : vertical;
            abs_h = horizontal < 0 ? -horizontal : horizontal;
            smaller = abs_v < abs_h ? abs_v : abs_h;
            larger = abs_v < abs_h ? abs_h : abs_v;
            if (larger == 0) begin
                degrees = 0;
            end else begin
                ratio = ({13'd0, smaller} << 8) / larger;
                estimate = (ratio * (32'd15616 - (ratio << 4)) + 32'd32768) >> 16;
                degrees = estimate[8:0];
                if (abs_v > abs_h)
                    degrees = 9'sd90 - degrees;
                if (horizontal < 0)
                    degrees = 9'sd180 - degrees;
                if (vertical < 0)
                    degrees = -degrees;
            end
            angle_degrees = degrees;
        end
    endfunction

    wire signed [33:0] y_squared = y_filtered * y_filtered;
    wire signed [33:0] z_squared = z_filtered * z_filtered;
    wire [17:0] yz_length = integer_sqrt($unsigned(y_squared) + $unsigned(z_squared));

    // pitch = atan2(X, sqrt(Y^2 + Z^2)), roll = atan2(Y, Z).
    wire signed [8:0] pitch_now = angle_degrees(x_filtered, $signed({1'b0, yz_length}));
    wire signed [8:0] roll_now = angle_degrees(y_filtered, z_filtered);
    wire new_angles = filtered_valid && (x_filtered != 0 || y_filtered != 0 || z_filtered != 0);

    reg signed [8:0] last_pitch, last_roll;
    reg signed [8:0] pitch_reference, roll_reference;
    wire signed [9:0] relative_pitch = $signed({pitch_now[8], pitch_now})
                                     - $signed({pitch_reference[8], pitch_reference});
    wire signed [9:0] relative_roll = $signed({roll_now[8], roll_now})
                                    - $signed({roll_reference[8], roll_reference});

    always @(posedge clk) begin
        if (reset) begin
            last_pitch <= 0;
            last_roll <= 0;
        end else if (new_angles) begin
            last_pitch <= pitch_now;
            last_roll <= roll_now;
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            pitch <= 0;
            roll <= 0;
            pitch_reference <= 0;
            roll_reference <= 0;
        end else if (zero_pulse) begin
            pitch_reference <= new_angles ? pitch_now : last_pitch;
            roll_reference <= new_angles ? roll_now : last_roll;
            pitch <= 0;
            roll <= 0;
        end else if (new_angles) begin
            if (relative_pitch > 10'sd90)
                pitch <= 9'sd90;
            else if (relative_pitch < -10'sd90)
                pitch <= -9'sd90;
            else
                pitch <= relative_pitch[8:0];

            if (relative_roll > 10'sd180)
                roll <= 9'sd180;
            else if (relative_roll < -10'sd180)
                roll <= -9'sd180;
            else
                roll <= relative_roll[8:0];
        end
    end
endmodule
