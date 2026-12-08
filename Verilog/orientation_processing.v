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
    reg sample_pending;
    localparam [3:0] IDLE = 0, SQUARE = 1, SQRT_INIT = 2, SQRT_STEP = 3,
                     ANGLE_MAG = 4, DIV_INIT = 5, DIV_STEP = 6, COEFFICIENT = 7,
                     MULTIPLY = 8, ROUND = 9, OCTANT = 10, QUADRANT = 11,
                     SIGN = 12, CLAMP_INPUT = 13, PUBLISH = 14;
    reg [3:0] state;
    wire take_sample = (state == IDLE) && sample_pending;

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
            sample_pending <= 1'b0;
            x_filtered <= 0;
            y_filtered <= 0;
            z_filtered <= 0;
        end else begin
            if (sample_valid || take_sample)
                sample_pending <= sample_valid;
            if (sample_valid) begin
                x_filtered <= have_sample ? low_pass(x_sample, x_filtered) : x_sample;
                y_filtered <= have_sample ? low_pass(y_sample, y_filtered) : y_sample;
                z_filtered <= have_sample ? low_pass(z_sample, z_filtered) : z_sample;
                have_sample <= 1'b1;
            end
        end
    end

    // A sample is processed in 54 clocks at 100 MHz. The filter still
    // consumes every sample if a newer one arrives while the math is busy.
    reg signed [16:0] x_work, y_work, z_work;
    reg signed [33:0] y_squared, z_squared;

    // Restoring square root. Each clock consumes two radicand bits and
    // produces one root bit. The remainder and trial share one subtractor.
    reg [33:0] radicand;
    reg [17:0] sqrt_remainder;
    reg [16:0] sqrt_root;
    reg [4:0] steps_left;
    wire [19:0] sqrt_shifted = {sqrt_remainder, radicand[33:32]};
    wire [19:0] sqrt_trial = {1'b0, sqrt_root, 2'b01};
    wire [20:0] sqrt_difference = {1'b0, sqrt_shifted} - {1'b0, sqrt_trial};
    wire sqrt_bit = !sqrt_difference[20];

    // One angle datapath, used for pitch first and then for roll.
    // pitch = atan2(X, sqrt(Y^2 + Z^2)), roll = atan2(Y, Z).
    reg calculating_roll;
    reg [16:0] vertical_abs, horizontal_abs;
    reg vertical_negative, horizontal_negative, swapped;
    reg ratio_is_one;
    reg [16:0] divisor, div_remainder;
    reg [7:0] fraction;
    wire [17:0] div_shifted = {div_remainder, 1'b0};
    wire [18:0] div_difference = {1'b0, div_shifted} - {2'b00, divisor};
    wire div_bit = !div_difference[18];
    wire [8:0] ratio = {ratio_is_one, fraction};

    // Same fixed-point approximation as before: atan(r) in the first
    // octant is r * (45 + 16 * (1 - r)), with r represented in Q8.
    reg [13:0] coefficient;
    reg [22:0] product;
    reg signed [8:0] angle;
    reg signed [8:0] raw_pitch, raw_roll;
    reg signed [8:0] last_pitch, last_roll;
    reg signed [8:0] pitch_reference, roll_reference;
    reg signed [9:0] relative_pitch, relative_roll;
    wire signed [9:0] pitch_difference = $signed({raw_pitch[8], raw_pitch})
                                        - $signed({pitch_reference[8], pitch_reference});
    wire signed [9:0] roll_difference = $signed({raw_roll[8], raw_roll})
                                       - $signed({roll_reference[8], roll_reference});
    wire signed [9:0] pitch_from_last = $signed({raw_pitch[8], raw_pitch})
                                       - $signed({last_pitch[8], last_pitch});
    wire signed [9:0] roll_from_last = $signed({raw_roll[8], raw_roll})
                                      - $signed({last_roll[8], last_roll});

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
        end else begin
            case (state)
                IDLE: if (take_sample && (x_filtered != 0 || y_filtered != 0 || z_filtered != 0)) begin
                    x_work <= x_filtered;
                    y_work <= y_filtered;
                    z_work <= z_filtered;
                    calculating_roll <= 1'b0;
                    state <= SQUARE;
                end

                SQUARE: begin
                    y_squared <= y_work * y_work;
                    z_squared <= z_work * z_work;
                    state <= SQRT_INIT;
                end

                SQRT_INIT: begin
                    radicand <= $unsigned(y_squared) + $unsigned(z_squared);
                    sqrt_remainder <= 0;
                    sqrt_root <= 0;
                    steps_left <= 5'd17;
                    state <= SQRT_STEP;
                end

                SQRT_STEP: begin
                    radicand <= {radicand[31:0], 2'b00};
                    sqrt_remainder <= sqrt_bit ? sqrt_difference[17:0] : sqrt_shifted[17:0];
                    sqrt_root <= {sqrt_root[15:0], sqrt_bit};
                    steps_left <= steps_left - 1'b1;
                    if (steps_left == 1)
                        state <= ANGLE_MAG;
                end

                ANGLE_MAG: begin
                    if (calculating_roll) begin
                        vertical_abs <= y_work[16] ? -y_work : y_work;
                        horizontal_abs <= z_work[16] ? -z_work : z_work;
                        vertical_negative <= y_work[16];
                        horizontal_negative <= z_work[16];
                    end else begin
                        vertical_abs <= x_work[16] ? -x_work : x_work;
                        horizontal_abs <= sqrt_root;
                        vertical_negative <= x_work[16];
                        horizontal_negative <= 1'b0;
                    end
                    state <= DIV_INIT;
                end

                DIV_INIT: begin
                    swapped <= vertical_abs > horizontal_abs;
                    divisor <= vertical_abs > horizontal_abs ? vertical_abs : horizontal_abs;
                    div_remainder <= vertical_abs > horizontal_abs ? horizontal_abs : vertical_abs;
                    fraction <= 0;
                    ratio_is_one <= (vertical_abs == horizontal_abs) && (vertical_abs != 0);
                    steps_left <= 5'd8;
                    // Equal magnitudes give an exact ratio of 1, or 0 for (0,0).
                    state <= vertical_abs == horizontal_abs ? COEFFICIENT : DIV_STEP;
                end

                DIV_STEP: begin
                    div_remainder <= div_bit ? div_difference[16:0] : div_shifted[16:0];
                    fraction <= {fraction[6:0], div_bit};
                    steps_left <= steps_left - 1'b1;
                    if (steps_left == 1)
                        state <= COEFFICIENT;
                end

                COEFFICIENT: begin
                    coefficient <= 14'd15616 - {1'b0, ratio, 4'b0000};
                    state <= MULTIPLY;
                end

                MULTIPLY: begin
                    product <= ratio * coefficient;
                    state <= ROUND;
                end

                ROUND: begin
                    angle <= {2'b00, product[22:16]} + {8'b0, product[15]};
                    state <= OCTANT;
                end

                OCTANT: begin
                    if (swapped)
                        angle <= 9'sd90 - angle;
                    state <= QUADRANT;
                end

                QUADRANT: begin
                    if (horizontal_negative)
                        angle <= 9'sd180 - angle;
                    state <= SIGN;
                end

                SIGN: begin
                    if (calculating_roll) begin
                        raw_roll <= vertical_negative ? -angle : angle;
                        state <= CLAMP_INPUT;
                    end else begin
                        raw_pitch <= vertical_negative ? -angle : angle;
                        calculating_roll <= 1'b1;
                        state <= ANGLE_MAG;
                    end
                end

                CLAMP_INPUT: begin
                    // Account for a zero press on this edge when preparing the
                    // output. A press on the publish edge also overrides it.
                    relative_pitch <= zero_pulse ? pitch_from_last : pitch_difference;
                    relative_roll <= zero_pulse ? roll_from_last : roll_difference;
                    state <= PUBLISH;
                end

                PUBLISH: state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            pitch <= 0;
            roll <= 0;
            last_pitch <= 0;
            last_roll <= 0;
            pitch_reference <= 0;
            roll_reference <= 0;
        end else begin
            if (state == PUBLISH) begin
                last_pitch <= raw_pitch;
                last_roll <= raw_roll;
            end

            if (zero_pulse) begin
                pitch_reference <= state == PUBLISH ? raw_pitch : last_pitch;
                roll_reference <= state == PUBLISH ? raw_roll : last_roll;
                pitch <= 0;
                roll <= 0;
            end else if (state == PUBLISH) begin
                if (relative_pitch > 10'sd90)
                    pitch <= 9'sd90;
                else if (relative_pitch < -10'sd90)
                    pitch <= -9'sd90;
                else
                    pitch <= relative_pitch[8:0];

                // Use the shortest signed difference across the +/-180 boundary.
                if (relative_roll > 10'sd180)
                    roll <= relative_roll - 10'sd360;
                else if (relative_roll < -10'sd180)
                    roll <= relative_roll + 10'sd360;
                else
                    roll <= relative_roll[8:0];
            end
        end
    end
endmodule
