`timescale 1ns / 1ps
// Frame-capture testbench for vga_horizon.
// Acts like a monitor: it rebuilds the picture ONLY from hsync/vsync/rgb (the real
// outputs), so it also proves that the sync alignment and the blanking are right.
//
// Run:   vvp tb +PITCH=20 +ROLL=-30 +OUT=frame.ppm
// Then view/convert frame.ppm (see sim/run_sim.sh).
module tb_vga_horizon;
    reg clk = 0;
    reg reset = 1;
    always #5 clk = ~clk;                           // 100 MHz

    integer pitch_i = 0, roll_i = 0;
    reg signed [8:0] pitch, roll;
    reg [8*128-1:0] outname;

    wire [3:0] vga_r, vga_g, vga_b;
    wire       vga_hs, vga_vs;

    vga_horizon dut (
        .clk(clk), .reset(reset), .pitch(pitch), .roll(roll),
        .vga_r(vga_r), .vga_g(vga_g), .vga_b(vga_b),
        .vga_hs(vga_hs), .vga_vs(vga_vs)
    );

    // frame buffer: 640*480 x 12-bit
    reg [11:0] fb [0:307199];

    // monitor-style reconstruction
    reg     hs_prev = 1, vs_prev = 1;
    integer col_since = 0;          // pixel ticks since hsync rose (back porch starts at 0)
    integer rises_since_vs = -1;    // hsync rises since vsync rose (-1 = waiting for first vsync)
    integer row, col;
    integer captured = 0;
    integer rows_done = 0;
    integer nonblack_in_blank = 0;
    reg     capturing_done = 0;

    always @(posedge clk) if (!reset && dut.pix_en && !capturing_done) begin
        // edges
        if (!vs_prev && vga_vs) rises_since_vs = 0;
        if (!hs_prev && vga_hs) begin
            col_since = 0;
            if (rises_since_vs >= 0) rises_since_vs = rises_since_vs + 1;
        end else begin
            col_since = col_since + 1;
        end

        if (rises_since_vs >= 33) begin
            row = rises_since_vs - 33;
            col = col_since - 48;
            if (row < 480 && col >= 0 && col < 640) begin
                fb[row*640 + col] = {vga_r, vga_g, vga_b};
                captured = captured + 1;
                if (row == 479 && col == 639) capturing_done = 1;
            end
            // outside the 640 columns the output must be black
            else if ({vga_r, vga_g, vga_b} != 12'h000 && row < 480) nonblack_in_blank = nonblack_in_blank + 1;
        end

        hs_prev = vga_hs;
        vs_prev = vga_vs;
    end

    integer fd, i;
    initial begin
        if (!$value$plusargs("PITCH=%d", pitch_i)) pitch_i = 0;
        if (!$value$plusargs("ROLL=%d",  roll_i))  roll_i  = 0;
        if (!$value$plusargs("OUT=%s", outname))   outname = "frame.ppm";
        pitch = pitch_i;
        roll  = roll_i;

        repeat (10) @(posedge clk);
        reset = 0;

        wait (capturing_done);
        #100;

        fd = $fopen(outname, "w");
        $fwrite(fd, "P3\n640 480\n255\n");
        for (i = 0; i < 307200; i = i + 1)
            $fwrite(fd, "%0d %0d %0d\n", fb[i][11:8]*17, fb[i][7:4]*17, fb[i][3:0]*17);
        $fclose(fd);

        $display("pitch=%0d roll=%0d : captured %0d px, non-black pixels in horizontal blanking = %0d",
                 pitch_i, roll_i, captured, nonblack_in_blank);
        if (captured != 307200) $display("FAIL: expected 307200 visible pixels");
        $finish;
    end

    initial begin
        #100_000_000;
        $display("FAIL: timeout");
        $finish;
    end
endmodule
