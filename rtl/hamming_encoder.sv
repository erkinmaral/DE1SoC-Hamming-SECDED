// =============================================================================
// hamming_encoder.sv
// -----------------------------------------------------------------------------
// Extended Hamming (16,11) SECDED Encoder
//
// 11 bit veriyi alır; 4 Hamming parite biti (p1, p2, p4, p8) ile 1 overall
// parite biti (p0) ekleyerek 16 bitlik codeword üretir.
//
// Codeword bit yerleşimi (LSB = bit 0):
//   bit  0 : p0  (overall parity)
//   bit  1 : p1
//   bit  2 : p2
//   bit  3 : d3   <- data_in[0]
//   bit  4 : p4
//   bit  5 : d5   <- data_in[1]
//   bit  6 : d6   <- data_in[2]
//   bit  7 : d7   <- data_in[3]
//   bit  8 : p8
//   bit  9 : d9   <- data_in[4]
//   bit 10 : d10  <- data_in[5]
//   bit 11 : d11  <- data_in[6]
//   bit 12 : d12  <- data_in[7]
//   bit 13 : d13  <- data_in[8]
//   bit 14 : d14  <- data_in[9]
//   bit 15 : d15  <- data_in[10]
//
// Tamamen kombinasyoneldir; clock veya reset kullanılmaz.
// =============================================================================

`default_nettype none

module hamming_encoder (
    input  wire [10:0] data_in,   // 11-bit kullanıcı verisi
    output wire [15:0] codeword   // 16-bit Hamming codeword
);

    // -------------------------------------------------------------------------
    // 1) Veri bitlerini codeword içindeki konumlarına yerleştir
    // -------------------------------------------------------------------------
    wire d3, d5, d6, d7, d9, d10, d11, d12, d13, d14, d15;

    assign d3  = data_in[0];
    assign d5  = data_in[1];
    assign d6  = data_in[2];
    assign d7  = data_in[3];
    assign d9  = data_in[4];
    assign d10 = data_in[5];
    assign d11 = data_in[6];
    assign d12 = data_in[7];
    assign d13 = data_in[8];
    assign d14 = data_in[9];
    assign d15 = data_in[10];

    // -------------------------------------------------------------------------
    // 2) Hamming parite bitleri (spec'teki formüller)
    //    p1 -> bit pozisyonunun bit0'ı 1 olan tüm veri bitlerinin XOR'u
    //    p2 -> bit pozisyonunun bit1'i 1 olan tüm veri bitlerinin XOR'u
    //    p4 -> bit pozisyonunun bit2'si 1 olan tüm veri bitlerinin XOR'u
    //    p8 -> bit pozisyonunun bit3'ü 1 olan tüm veri bitlerinin XOR'u
    // -------------------------------------------------------------------------
    wire p1, p2, p4, p8;

    assign p1 = d3 ^ d5  ^ d7  ^ d9  ^ d11 ^ d13 ^ d15;
    assign p2 = d3 ^ d6  ^ d7  ^ d10 ^ d11 ^ d14 ^ d15;
    assign p4 = d5 ^ d6  ^ d7  ^ d12 ^ d13 ^ d14 ^ d15;
    assign p8 = d9 ^ d10 ^ d11 ^ d12 ^ d13 ^ d14 ^ d15;

    // -------------------------------------------------------------------------
    // 3) Overall parite (Extended Hamming, SECDED için)
    //    p0 = codeword[15:1] içindeki tüm bitlerin XOR'u
    // -------------------------------------------------------------------------
    wire p0;

    assign p0 = p1 ^ p2 ^ p4 ^ p8
              ^ d3 ^ d5 ^ d6 ^ d7
              ^ d9 ^ d10 ^ d11 ^ d12 ^ d13 ^ d14 ^ d15;

    // -------------------------------------------------------------------------
    // 4) 16-bit codeword'ü monte et
    // -------------------------------------------------------------------------
    assign codeword[0]  = p0;
    assign codeword[1]  = p1;
    assign codeword[2]  = p2;
    assign codeword[3]  = d3;
    assign codeword[4]  = p4;
    assign codeword[5]  = d5;
    assign codeword[6]  = d6;
    assign codeword[7]  = d7;
    assign codeword[8]  = p8;
    assign codeword[9]  = d9;
    assign codeword[10] = d10;
    assign codeword[11] = d11;
    assign codeword[12] = d12;
    assign codeword[13] = d13;
    assign codeword[14] = d14;
    assign codeword[15] = d15;

endmodule

`default_nettype wire
