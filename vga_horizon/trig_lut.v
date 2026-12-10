`timescale 1ns / 1ps
// -----------------------------------------------------------------------------
// trig_lut.v
// sin/cos of an angle given in whole degrees, as Q8 fixed point (256 = 1.0).
//   angle   : signed 9-bit degrees. Values beyond +-180 saturate to +-180.
//   sin_q8  : sin(angle) * 256   (range -256..256)
//   cos_q8  : cos(angle) * 256   (range -256..256)
// Only a 0..90 degree table is stored and the other quadrants use symmetry.
// Purely combinationa!!!! so register the outputs if you use them in a fast path.
// -----------------------------------------------------------------------------
module trig_lut (
    input  wire signed [8:0] angle,
    output reg  signed [9:0] sin_q8,
    output reg  signed [9:0] cos_q8
);
    // 0..90 degree sine table, Q8
    function [8:0] sin_rom;
        input [6:0] a;
        begin
            case (a)
            7'd0: sin_rom = 9'd0;
            7'd1: sin_rom = 9'd4;
            7'd2: sin_rom = 9'd9;
            7'd3: sin_rom = 9'd13;
            7'd4: sin_rom = 9'd18;
            7'd5: sin_rom = 9'd22;
            7'd6: sin_rom = 9'd27;
            7'd7: sin_rom = 9'd31;
            7'd8: sin_rom = 9'd36;
            7'd9: sin_rom = 9'd40;
            7'd10: sin_rom = 9'd44;
            7'd11: sin_rom = 9'd49;
            7'd12: sin_rom = 9'd53;
            7'd13: sin_rom = 9'd58;
            7'd14: sin_rom = 9'd62;
            7'd15: sin_rom = 9'd66;
            7'd16: sin_rom = 9'd71;
            7'd17: sin_rom = 9'd75;
            7'd18: sin_rom = 9'd79;
            7'd19: sin_rom = 9'd83;
            7'd20: sin_rom = 9'd88;
            7'd21: sin_rom = 9'd92;
            7'd22: sin_rom = 9'd96;
            7'd23: sin_rom = 9'd100;
            7'd24: sin_rom = 9'd104;
            7'd25: sin_rom = 9'd108;
            7'd26: sin_rom = 9'd112;
            7'd27: sin_rom = 9'd116;
            7'd28: sin_rom = 9'd120;
            7'd29: sin_rom = 9'd124;
            7'd30: sin_rom = 9'd128;
            7'd31: sin_rom = 9'd132;
            7'd32: sin_rom = 9'd136;
            7'd33: sin_rom = 9'd139;
            7'd34: sin_rom = 9'd143;
            7'd35: sin_rom = 9'd147;
            7'd36: sin_rom = 9'd150;
            7'd37: sin_rom = 9'd154;
            7'd38: sin_rom = 9'd158;
            7'd39: sin_rom = 9'd161;
            7'd40: sin_rom = 9'd165;
            7'd41: sin_rom = 9'd168;
            7'd42: sin_rom = 9'd171;
            7'd43: sin_rom = 9'd175;
            7'd44: sin_rom = 9'd178;
            7'd45: sin_rom = 9'd181;
            7'd46: sin_rom = 9'd184;
            7'd47: sin_rom = 9'd187;
            7'd48: sin_rom = 9'd190;
            7'd49: sin_rom = 9'd193;
            7'd50: sin_rom = 9'd196;
            7'd51: sin_rom = 9'd199;
            7'd52: sin_rom = 9'd202;
            7'd53: sin_rom = 9'd204;
            7'd54: sin_rom = 9'd207;
            7'd55: sin_rom = 9'd210;
            7'd56: sin_rom = 9'd212;
            7'd57: sin_rom = 9'd215;
            7'd58: sin_rom = 9'd217;
            7'd59: sin_rom = 9'd219;
            7'd60: sin_rom = 9'd222;
            7'd61: sin_rom = 9'd224;
            7'd62: sin_rom = 9'd226;
            7'd63: sin_rom = 9'd228;
            7'd64: sin_rom = 9'd230;
            7'd65: sin_rom = 9'd232;
            7'd66: sin_rom = 9'd234;
            7'd67: sin_rom = 9'd236;
            7'd68: sin_rom = 9'd237;
            7'd69: sin_rom = 9'd239;
            7'd70: sin_rom = 9'd241;
            7'd71: sin_rom = 9'd242;
            7'd72: sin_rom = 9'd243;
            7'd73: sin_rom = 9'd245;
            7'd74: sin_rom = 9'd246;
            7'd75: sin_rom = 9'd247;
            7'd76: sin_rom = 9'd248;
            7'd77: sin_rom = 9'd249;
            7'd78: sin_rom = 9'd250;
            7'd79: sin_rom = 9'd251;
            7'd80: sin_rom = 9'd252;
            7'd81: sin_rom = 9'd253;
            7'd82: sin_rom = 9'd254;
            7'd83: sin_rom = 9'd254;
            7'd84: sin_rom = 9'd255;
            7'd85: sin_rom = 9'd255;
            7'd86: sin_rom = 9'd255;
            7'd87: sin_rom = 9'd256;
            7'd88: sin_rom = 9'd256;
            7'd89: sin_rom = 9'd256;
            7'd90: sin_rom = 9'd256;
            default: sin_rom = 9'd0;
            endcase
        end
    endfunction

    // |angle|, saturated to 180
    wire        neg     = angle[8];
    wire [8:0]  mag_raw = neg ? (~angle + 9'd1) : angle;       // -(-256) = 256 fits in 9 bits
    wire [7:0]  mag     = (mag_raw > 9'd180) ? 8'd180 : mag_raw[7:0];

    // Quadrant folding
    wire        q2      = (mag > 8'd90);                        // 90..180 : cos is negative
    wire [6:0]  s_idx   = q2 ? (8'd180 - mag) : mag[6:0];
    wire [6:0]  c_idx   = q2 ? (mag - 8'd90)  : (8'd90 - mag);

    wire [8:0]  s_abs   = sin_rom(s_idx);
    wire [8:0]  c_abs   = sin_rom(c_idx);

    always @(*) begin
        sin_q8 = neg ? -$signed({1'b0, s_abs}) : $signed({1'b0, s_abs});
        cos_q8 = q2  ? -$signed({1'b0, c_abs}) : $signed({1'b0, c_abs});
    end
endmodule
