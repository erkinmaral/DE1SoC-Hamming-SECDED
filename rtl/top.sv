// ============================================================
// top.sv  —  Kişi 4
// DE1-SoC üst modülü — Extended Hamming (16,11) SECDED Demo
//
// GİRİŞ/ÇIKIŞ HARİTASI:
//   SW[9:0]   → data_in[9:0]
//   KEY[0]    → data_in[10]  (aktif-düşük, buton basılı = bit=1)
//   KEY[1]    → Hata enjeksiyonu aç/kapa (basılı tutunca hata enjekte eder)
//   KEY[2]    → flip_count döngüsü (her basışta 0→1→2→3→0)
//   KEY[3]    → Reset (aktif-düşük)
//
//   LEDR[9:0] → decoded[9:0]  (düzeltilmiş çıkış veri)
//
//   HEX5      → codeword[15:12]  (codeword üst nibble)
//   HEX4      → codeword[11:8]
//   HEX3      → syndrome[3:0]   (hata pozisyonu)
//   HEX2      → error_status    (0=yok, 1=düzeltildi, 2=tespit edildi)
//   HEX1      → decoded[7:4]
//   HEX0      → decoded[3:0]
//
//   GPIO_TX   → UART TX çıkışı (115200 8N1, GPIO_0[0] pinine atanacak)
//
// SignalTap probe isimleri (Hafta 2 entegrasyonu için):
//   data_in   (11 bit) → sw_data
//   codeword  (16 bit)
//   received  (16 bit)
//   syndrome  (5 bit)
//   corrected (16 bit)
//   decoded   (11 bit) → decoded_data
//   error_status (2 bit)
//
// BAĞIMLILIKLAR (diğer kişilerin dosyaları):
//   hamming_encoder.sv  → Kişi 1
//   debounce.sv         → Kişi 1
//   syndrome_calc.sv    → Kişi 2
//   error_corrector.sv  → Kişi 3
//   hamming_decoder.sv  → Kişi 3
//
// Debounce arayüzü (Kişi 1'in yazacağı port isimleri):
//   module debounce(
//       input  logic clk, rst_n, btn_raw,
//       output logic btn_pulse   // basışta tek cycle HIGH
//   );
// ============================================================
module top (
    input  logic        CLOCK_50,
    input  logic [9:0]  SW,
    input  logic [3:0]  KEY,        // aktif-düşük
    output logic [9:0]  LEDR,
    output logic [6:0]  HEX0,
    output logic [6:0]  HEX1,
    output logic [6:0]  HEX2,
    output logic [6:0]  HEX3,
    output logic [6:0]  HEX4,
    output logic [6:0]  HEX5,
    output logic        GPIO_TX     // UART TX → GPIO_0[0]
);

    // ----------------------------------------------------------
    // Reset
    // ----------------------------------------------------------
    logic rst_n;
    assign rst_n = KEY[3];    // KEY[3] basılı (=0) → reset aktif

    // ----------------------------------------------------------
    // Veri girişi
    // SW[9:0] = data[9:0]
    // KEY[0]  = data[10]  (aktif-düşük: basılı=0 → data=1 → ters çevir)
    // ----------------------------------------------------------
    logic [10:0] data_in;
    assign data_in = {~KEY[0], SW[9:0]};

    // ----------------------------------------------------------
    // İç sinyaller (SignalTap probe listesiyle eşleşik isimler)
    // ----------------------------------------------------------
    logic [15:0] codeword;
    logic [15:0] received;
    logic [15:0] corrected;
    logic [4:0]  syndrome;
    logic [10:0] decoded;
    logic [1:0]  error_status;
    logic [1:0]  flip_count;
    logic [15:0] noisy;

    // ----------------------------------------------------------
    // Debounce — KEY[1] ve KEY[2]
    // KEY[1]: hata enjeksiyon tetikleyici (UART gönderimi için pulse)
    // KEY[2]: flip_count artırma
    // ----------------------------------------------------------
    logic key1_pulse, key2_pulse;

    debounce u_deb1 (
        .clk      (CLOCK_50),
        .rst_n    (rst_n),
        .btn_n    (KEY[1]),
        .btn_pulse(key1_pulse)
    );

    debounce u_deb2 (
        .clk      (CLOCK_50),
        .rst_n    (rst_n),
        .btn_n    (KEY[2]),
        .btn_pulse(key2_pulse)
    );

    // ----------------------------------------------------------
    // flip_count kaydedicisi
    // KEY[2] basıldığında 0→1→2→3→0 döngüsü
    // ----------------------------------------------------------
    always_ff @(posedge CLOCK_50 or negedge rst_n) begin
        if (!rst_n)
            flip_count <= 2'b00;
        else if (key2_pulse)
            flip_count <= flip_count + 1;
    end

    // ----------------------------------------------------------
    // Hamming Encoder  (Kişi 1)
    // ----------------------------------------------------------
    hamming_encoder u_encoder (
        .data_in  (data_in),
        .codeword (codeword)
    );

    // ----------------------------------------------------------
    // Error Injector  (Kişi 4)
    // ----------------------------------------------------------
    error_injector u_injector (
        .clk         (CLOCK_50),
        .rst_n       (rst_n),
        .codeword_in (codeword),
        .flip_count  (flip_count),
        .noisy_out   (noisy)
    );

    // KEY[1] basıldığı anda noisy'yi latch'le — HEX3 sabit pozisyon gösterir
    logic [15:0] noisy_latched;
    always_ff @(posedge CLOCK_50 or negedge rst_n) begin
        if (!rst_n)
            noisy_latched <= '0;
        else if (key1_pulse)
            noisy_latched <= noisy;
    end

    assign received = (~KEY[1]) ? noisy_latched : codeword;

    // ----------------------------------------------------------
    // Syndrome Calculator  (Kişi 2)
    // ----------------------------------------------------------
    syndrome_calc u_syndrome (
        .received(received),
        .syndrome(syndrome)
    );

    // ----------------------------------------------------------
    // Error Corrector  (Kişi 3)
    // ----------------------------------------------------------
    error_corrector u_corrector (
        .received    (received),
        .syndrome    (syndrome),
        .corrected   (corrected),
        .error_status(error_status)
    );

    // ----------------------------------------------------------
    // Hamming Decoder  (Kişi 3)
    // ----------------------------------------------------------
    hamming_decoder u_decoder (
        .corrected(corrected),
        .data_out (decoded)
    );

    // ----------------------------------------------------------
    // LED çıkışı
    // ----------------------------------------------------------
    assign LEDR[9:0] = decoded[9:0];

    // ----------------------------------------------------------
    // 7-Segment sürücüleri  (Kişi 4 — seg7_driver.sv)
    //
    //  HEX5 | HEX4 : codeword üst byte  (codeword[15:8])
    //  HEX3         : syndrome           (hata pozisyonu 0-15)
    //  HEX2         : error_status       (0/1/2)
    //  HEX1 | HEX0 : decoded data        (decoded[7:0])
    // ----------------------------------------------------------
    seg7_driver u_hex5 (.hex_in(codeword[15:12]),      .seg_out(HEX5));
    seg7_driver u_hex4 (.hex_in(codeword[11:8]),        .seg_out(HEX4));
    seg7_driver u_hex3 (.hex_in(syndrome[3:0]),         .seg_out(HEX3));
    seg7_driver u_hex2 (.hex_in({2'b00, error_status}), .seg_out(HEX2));
    seg7_driver u_hex1 (.hex_in(decoded[7:4]),          .seg_out(HEX1));
    seg7_driver u_hex0 (.hex_in(decoded[3:0]),          .seg_out(HEX0));

    // ----------------------------------------------------------
    // UART TX  (Kişi 4 — jtag_uart_tx.sv)
    // KEY[1] basıldığında received (hatalı) codeword'ü PC'ye gönderir
    // ----------------------------------------------------------
    logic [15:0] uart_data;
    logic        uart_start;

    always_ff @(posedge CLOCK_50 or negedge rst_n) begin
        if (!rst_n) begin
            uart_data  <= '0;
            uart_start <= 1'b0;
        end else begin
            uart_start <= key1_pulse;
            if (key1_pulse)
                uart_data <= (~KEY[1]) ? noisy : codeword;
        end
    end

    jtag_uart_tx u_uart (
        .clk     (CLOCK_50),
        .rst_n   (rst_n),
        .codeword(uart_data),
        .tx_start(uart_start),
        .tx_pin  (GPIO_TX),
        .tx_busy ()
    );

endmodule
