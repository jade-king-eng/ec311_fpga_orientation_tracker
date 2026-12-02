`timescale 1ns/1ps
module tb_demo;
  reg clk=0; always #5 clk=~clk;
  reg [15:0] sw = 0; reg rstn = 0;
  wire [3:0] r,g,b; wire hs,vs;
  horizon_demo_top #(.SWEEP_BITS(4)) dut(.CLK100MHZ(clk),.CPU_RESETN(rstn),.SW(sw),.VGA_R(r),.VGA_G(g),.VGA_B(b),.VGA_HS(hs),.VGA_VS(vs));
  integer pmin=999,pmax=-999,rmin=999,rmax=-999;
  always @(posedge clk) if (sw[15] && rstn) begin
    if (dut.pitch_sel < pmin) pmin = dut.pitch_sel; if (dut.pitch_sel > pmax) pmax = dut.pitch_sel;
    if (dut.roll_sel  < rmin) rmin = dut.roll_sel;  if (dut.roll_sel  > rmax) rmax = dut.roll_sel;
  end
  initial begin
    #100 rstn = 1;
    // manual mode checks
    sw = 16'b0; #20; $display("all off      : pitch=%0d roll=%0d (want 0,0)", dut.pitch_sel, dut.roll_sel);
    sw[5:0] = 6'b000101; sw[12:6] = 7'b0001010; #20; $display("p=+10,r=+30  : pitch=%0d roll=%0d (want 10,30)", dut.pitch_sel, dut.roll_sel);
    sw[5:0] = 6'b111011; sw[12:6] = 7'b1110110; #20; $display("p=-10,r=-30  : pitch=%0d roll=%0d (want -10,-30)", dut.pitch_sel, dut.roll_sel);
    sw[5:0] = 6'b100000; sw[12:6] = 7'b1000000; #20; $display("extremes     : pitch=%0d roll=%0d (want -64,-192)", dut.pitch_sel, dut.roll_sel);
    sw[5:0] = 6'b011111; sw[12:6] = 7'b0111111; #20; $display("extremes     : pitch=%0d roll=%0d (want 62,189)", dut.pitch_sel, dut.roll_sel);
    // auto mode
    sw = 16'h8000; #3_000_000;
    $display("auto sweep   : pitch %0d..%0d (want -30..30), roll %0d..%0d (want -45..45)", pmin,pmax,rmin,rmax);
    $finish;
  end
endmodule
