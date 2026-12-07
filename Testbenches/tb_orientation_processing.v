`timescale 1ns / 1ps

module tb_orientation_processing;
    reg clk = 0;
    always #5 clk = ~clk;

    reg reset = 0;
    reg sample_valid = 0;
    reg zero_pulse = 0;
    reg signed [11:0] accel_x = 0, accel_y = 0, accel_z = 0;
    wire signed [8:0] pitch, roll;
    integer failures = 0;
    integer i;
    localparam integer MAX_ANGLE_CYCLES = 54;

    orientation_processing #(.X_OFFSET(12'sd10)) dut (
        .clk(clk), .reset(reset), .sample_valid(sample_valid),
        .zero_pulse(zero_pulse), .accel_x(accel_x), .accel_y(accel_y),
        .accel_z(accel_z), .pitch(pitch), .roll(roll)
    );

    // x is the desired corrected reading. Add the simulated X-axis bias.
    task start_sample;
        input signed [11:0] x, y, z;
        begin
            @(negedge clk);
            accel_x = x + 12'sd10;
            accel_y = y;
            accel_z = z;
            sample_valid = 1;
            @(negedge clk);
            sample_valid = 0;
        end
    endtask

    task send_sample;
        input signed [11:0] x, y, z;
        begin
            start_sample(x, y, z);
            repeat (MAX_ANGLE_CYCLES) @(negedge clk);
        end
    endtask

    task press_zero;
        begin
            @(negedge clk);
            zero_pulse = 1;
            @(negedge clk);
            zero_pulse = 0;
        end
    endtask

    task check_angles;
        input signed [8:0] expected_pitch, expected_roll;
        begin
            if (pitch !== expected_pitch || roll !== expected_roll) begin
                failures = failures + 1;
                $display("FAIL: expected pitch=%0d roll=%0d, got pitch=%0d roll=%0d",
                         expected_pitch, expected_roll, pitch, roll);
            end
        end
    endtask

    initial begin
        @(negedge clk);
        reset = 1;
        @(negedge clk);
        reset = 0;

        send_sample(0, 0, 1000);
        check_angles(0, 0);

        start_sample(1000, 0, 1000);
        repeat (MAX_ANGLE_CYCLES - 1) begin
            @(negedge clk);
            check_angles(0, 0); // Outputs hold while the next result is calculated.
        end
        @(negedge clk);
        check_angles(14, 0); // one filtered step: atan2(250, 1000)
        for (i = 0; i < 40; i = i + 1)
            send_sample(1000, 0, 1000);
        check_angles(45, 0);

        // Press zero away from the sample pulse.
        press_zero;
        check_angles(0, 0);
        send_sample(1000, 0, 1000);
        check_angles(0, 0);

        for (i = 0; i < 40; i = i + 1)
            send_sample(0, -1000, 1000);
        check_angles(-45, -45);

        // A -135-degree reading relative to +135 clamps to -180.
        for (i = 0; i < 40; i = i + 1)
            send_sample(0, 1000, -1000);
        press_zero;
        check_angles(0, 0);
        for (i = 0; i < 40; i = i + 1)
            send_sample(0, -1000, -1000);
        check_angles(0, -180);
        repeat (3) @(negedge clk);
        check_angles(0, -180);

        // Re-zero at -135, then return to +135 to cover the upper clamp.
        press_zero;
        check_angles(0, 0);
        for (i = 0; i < 40; i = i + 1)
            send_sample(0, 1000, -1000);
        check_angles(0, 180);

        // Relative pitch also clamps when opposite tilts differ by >90.
        for (i = 0; i < 40; i = i + 1)
            send_sample(1000, 0, 250);
        press_zero;
        check_angles(0, 0);
        for (i = 0; i < 40; i = i + 1)
            send_sample(-1000, 0, 250);
        check_angles(-90, 0);
        press_zero;
        for (i = 0; i < 40; i = i + 1)
            send_sample(1000, 0, 250);
        check_angles(90, 0);

        if (failures == 0)
            $display("PASS: orientation processing");
        else
            $display("FAIL: %0d test case(s)", failures);
        $finish;
    end
endmodule
