// ============================================================
// error_injector.sv  —  Kişi 4
// LFSR tabanlı hata enjektörü
// flip_count seçimine göre codeword'e pseudo-random bit flip uygular.
//
// flip_count:
//   2'b00 → hata yok
//   2'b01 → 1 bit flip (SECDED düzeltir)
//   2'b10 → 2 bit flip (SECDED algılar, düzeltemez)
//   2'b11 → 3 bit flip (SECDED çöker — test amaçlı)
//
// Not: Sabit pozisyonlar yerine LFSR ile pseudo-random seçim yapılır.
//      Böylece her codeword'de farklı bitler bozulur; daha gerçekçi test.
//      Fakat LFSR bu modülde kombinasyonel değil; top.sv'den clk/rst_n
//      gelir. Saf kombinasyonel versiyon istenirse alt kısımdaki
//      fixed_injector modülü kullanılabilir.
// ============================================================
module error_injector (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [15:0] codeword_in,
    input  logic [1:0]  flip_count,   // 00=yok 01=1bit 10=2bit 11=3bit
    output logic [15:0] noisy_out
);
    // --- 16-bit Galois LFSR ---
    // Polinom: x^16 + x^14 + x^13 + x^11 + 1
    // Hiçbir zaman sıfıra gitmez (initial value ≠ 0)
    logic [15:0] lfsr;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            lfsr <= 16'hACE1;   // sıfır olmayan başlangıç değeri
        else
            // Galois LFSR adımı
            lfsr <= {1'b0, lfsr[15:1]} ^ (lfsr[0] ? 16'hB400 : 16'h0000);
    end

    // LFSR'dan 3 ayrı bit pozisyonu çıkar (4-bit dilimler → mod 16)
    logic [3:0] pos0, pos1, pos2;
    assign pos0 = lfsr[3:0];             // 0..15 arası
    assign pos1 = lfsr[7:4] ^ 4'b0101;  // farklı pozisyon (XOR ile kaydır)
    assign pos2 = lfsr[11:8] ^ 4'b1010;

    // pos1 == pos0 ise kaydır
    logic [3:0] pos1_safe, pos2_safe;
    assign pos1_safe = (pos1 == pos0)         ? pos1 + 1 : pos1;
    assign pos2_safe = (pos2 == pos0 || pos2 == pos1_safe) ? pos2 + 2 : pos2;

    always_comb begin
        case (flip_count)
            2'b00: noisy_out = codeword_in;
            2'b01: begin
                noisy_out        = codeword_in;
                noisy_out[pos0]  = ~codeword_in[pos0];
            end
            2'b10: begin
                noisy_out            = codeword_in;
                noisy_out[pos0]      = ~codeword_in[pos0];
                noisy_out[pos1_safe] = ~codeword_in[pos1_safe];
            end
            2'b11: begin
                noisy_out            = codeword_in;
                noisy_out[pos0]      = ~codeword_in[pos0];
                noisy_out[pos1_safe] = ~codeword_in[pos1_safe];
                noisy_out[pos2_safe] = ~codeword_in[pos2_safe];
            end
            default: noisy_out = codeword_in;
        endcase
    end

endmodule
