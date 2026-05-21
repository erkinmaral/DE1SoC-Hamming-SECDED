// ============================================================
// seg7_driver.sv  —  Kişi 4
// 4-bit hex → 7-segment decoder
// DE1-SoC HEX0–HEX5 için aktif-düşük (common anode)
// Segment yakmak için ilgili bit = 0 yazılır.
//
// Segment sırası: seg_out[6:0] = {g, f, e, d, c, b, a}
//        ---a---
//       |       |
//       f       b
//       |       |
//        ---g---
//       |       |
//       e       c
//       |       |
//        ---d---
// ============================================================
module seg7_driver (
    input  logic [3:0] hex_in,
    output logic [6:0] seg_out   // aktif-düşük: 0 = segment AÇIK
);
    always_comb begin
        case (hex_in)
            4'h0: seg_out = 7'b1000000; // 0
            4'h1: seg_out = 7'b1111001; // 1
            4'h2: seg_out = 7'b0100100; // 2
            4'h3: seg_out = 7'b0110000; // 3
            4'h4: seg_out = 7'b0011001; // 4
            4'h5: seg_out = 7'b0010010; // 5
            4'h6: seg_out = 7'b0000010; // 6
            4'h7: seg_out = 7'b1111000; // 7
            4'h8: seg_out = 7'b0000000; // 8
            4'h9: seg_out = 7'b0010000; // 9
            4'ha: seg_out = 7'b0001000; // A
            4'hb: seg_out = 7'b0000011; // b
            4'hc: seg_out = 7'b1000110; // C
            4'hd: seg_out = 7'b0100001; // d
            4'he: seg_out = 7'b0000110; // E
            4'hf: seg_out = 7'b0001110; // F
            default: seg_out = 7'b1111111; // tümü kapalı
        endcase
    end
endmodule
