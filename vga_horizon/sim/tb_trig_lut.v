`timescale 1ns/1ps
module tb_trig;
  reg signed [8:0] a; wire signed [9:0] s,c;
  trig_lut dut(.angle(a),.sin_q8(s),.cos_q8(c));
  integer i, worst=0, d, bad=0; real ref_s, ref_c; integer es, ec;
  initial begin
    for (i=-180;i<=180;i=i+1) begin
      a=i; #1;
      d = s*s + c*c - 65536; if (d<0) d=-d; if (d>worst) worst=d;
      ref_s = $sin(i*3.14159265358979/180.0)*256.0; ref_c = $cos(i*3.14159265358979/180.0)*256.0;
      es = s - $rtoi(ref_s + (ref_s<0?-0.5:0.5)); ec = c - $rtoi(ref_c + (ref_c<0?-0.5:0.5));
      if (es>1||es<-1||ec>1||ec<-1) begin bad=bad+1; $display("bad at %0d: s=%0d c=%0d",i,s,c); end
    end
    a=-9'sd256; #1; $display("angle -256 saturates -> sin=%0d cos=%0d (want ~0,-256)", s, c);
    a= 9'sd255; #1; $display("angle +255 saturates -> sin=%0d cos=%0d (want ~0,-256)", s, c);
    $display("worst |sin^2+cos^2-65536| = %0d (of 65536), entries off by >1 LSB: %0d", worst, bad);
    $finish;
  end
endmodule
