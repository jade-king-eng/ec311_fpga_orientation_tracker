`timescale 1ns / 1ps
// Self-checking testbench for vga_timing.
// Checks (in pixel ticks):  hsync low = 96, hsync period = 800,
//                           vsync low = 2 lines (1600), vsync period = 525 lines (420000),
//                           visible pixels per frame = 640*480 = 307200.
module tb_vga_timing;
    reg clk = 0;
    reg reset = 1;
    always #5 clk = ~clk;                    // 100 MHz

    wire        pix_en, hsync, vsync, video_on, frame_tick;
    wire [9:0]  x, y;

    vga_timing dut (
        .clk(clk), .reset(reset), .pix_en(pix_en),
        .x(x), .y(y), .hsync(hsync), .vsync(vsync),
        .video_on(video_on), .frame_tick(frame_tick)
    );

    integer errors = 0;
    integer tick = 0;                        // running pixel-tick counter
    integer hs_fall_t = -1, vs_fall_t = -1;
    integer vis_cnt = 0;
    integer frames_checked = 0;
    integer lines_checked = 0;
    reg hs_prev = 1, vs_prev = 1;

    always @(posedge clk) if (!reset && pix_en) begin
        tick = tick + 1;

        // ---- hsync ----
        if (hs_prev && !hsync) begin
            if (hs_fall_t >= 0 && (tick - hs_fall_t) != 800) begin
                errors = errors + 1;
                $display("FAIL: hsync period = %0d (expected 800)", tick - hs_fall_t);
            end
            hs_fall_t = tick;
        end
        if (!hs_prev && hsync) begin
            if ((tick - hs_fall_t) != 96) begin
                errors = errors + 1;
                $display("FAIL: hsync low width = %0d (expected 96)", tick - hs_fall_t);
            end
            lines_checked = lines_checked + 1;
        end

        // ---- vsync ----
        if (vs_prev && !vsync) begin
            if (vs_fall_t >= 0 && (tick - vs_fall_t) != 525*800) begin
                errors = errors + 1;
                $display("FAIL: vsync period = %0d (expected %0d)", tick - vs_fall_t, 525*800);
            end
            vs_fall_t = tick;
        end
        if (!vs_prev && vsync) begin
            if ((tick - vs_fall_t) != 2*800) begin
                errors = errors + 1;
                $display("FAIL: vsync low width = %0d (expected 1600)", tick - vs_fall_t);
            end
        end

        // ---- visible pixel count per frame ----
        if (video_on) vis_cnt = vis_cnt + 1;
        if (frame_tick) begin
            if (vis_cnt != 640*480) begin
                errors = errors + 1;
                $display("FAIL: visible pixels in frame = %0d (expected 307200)", vis_cnt);
            end
            vis_cnt = 0;
            frames_checked = frames_checked + 1;
        end

        // ---- range sanity ----
        if (x > 799 || y > 524) begin
            errors = errors + 1;
            $display("FAIL: counter out of range x=%0d y=%0d", x, y);
        end

        hs_prev = hsync;
        vs_prev = vsync;
    end

    initial begin
        repeat (10) @(posedge clk);
        reset = 0;
        wait (frames_checked == 3);
        #100;
        if (errors == 0)
            $display("PASS: vga_timing OK (%0d lines, %0d frames checked)", lines_checked, frames_checked);
        else
            $display("FAILED with %0d error(s)", errors);
        $finish;
    end

    // watchdog
    initial begin
        #200_000_000;
        $display("FAIL: timeout");
        $finish;
    end
endmodule
