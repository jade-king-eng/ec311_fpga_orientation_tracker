`timescale 1ns / 1ps
module debouncer_tb;
    reg clk = 0, rst = 1, button = 0;
    wire level, pulse;
    integer pulse_count = 0;

    debouncer #(.DEBOUNCE_CYCLES(10)) db(.clk(clk), .rst(rst), .button(button), .debounced_button(level));
    edge_detector ed(.clk(clk), .rst(rst), .button_debounced(level), .button_trigger(pulse));

    always #5 clk = ~clk;
    always @(posedge clk) if (pulse) pulse_count = pulse_count + 1;

    initial begin
        #50 rst = 0;
        // bouncing: should NOT trigger
        repeat (4) begin #30 button = 1; #30 button = 0; end
        #100;
        if (pulse_count != 0) $display("FAIL: pulse during bounce");
        // clean press
        button = 1; #400;
        if (pulse_count != 1) $display("FAIL: expected 1 pulse, got %0d", pulse_count);
        button = 0; #200;
        button = 1; #400; button = 0; #100;
        if (pulse_count != 2) $display("FAIL: expected 2 pulses, got %0d", pulse_count);
        else $display("PASS: pulse_count = %0d", pulse_count);
        $finish;
    end
endmodule
