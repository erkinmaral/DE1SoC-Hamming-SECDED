// =============================================================================
// debounce.sv
// -----------------------------------------------------------------------------
// Buton Debounce + Rising-Edge Detector  (DE1-SoC KEY butonları için)
//
// DE1-SoC butonları AKTİF DÜŞÜK çalışır:
//   - Basılı   = 0
//   - Bırakılmış = 1
// Bu modül, ham (gürültülü) buton girişini içeride invert eder ve her gerçek
// basış olayında 1 clock genişliğinde "btn_pulse" üretir.
//
// Saat: 50 MHz (DE1-SoC dahili clock).
// Debounce süresi varsayılan ~20 ms = 1_000_000 cycle.
//
// Mimari:
//   1) 2-flop senkronizatör (metastability koruması)
//   2) Aktif-düşük → aktif-yüksek invert
//   3) Sayaç tabanlı debounce: giriş 20 ms boyunca sabit kalırsa commit
//   4) Rising-edge detector: stable 0→1 geçişinde 1 cycle pulse
// =============================================================================

`default_nettype none

module debounce #(
    parameter int unsigned CLK_FREQ_HZ      = 50_000_000,
    parameter int unsigned DEBOUNCE_TIME_MS = 20,
    parameter int unsigned DEBOUNCE_LIMIT   = (CLK_FREQ_HZ / 1000) * DEBOUNCE_TIME_MS,
    parameter int unsigned COUNTER_WIDTH    = $clog2(DEBOUNCE_LIMIT + 1)
) (
    input  wire clk,        // 50 MHz sistem clock
    input  wire rst_n,      // Aktif-düşük senkron reset (KEY[3])
    input  wire btn_n,      // Ham buton girişi (aktif-düşük)
    output wire btn_pulse   // Basış olayında 1 clock genişliğinde pulse
);

    // -------------------------------------------------------------------------
    // 1) 2-FF metastability senkronizatörü
    //    Reset değerleri 1 (idle) çünkü buton aktif-düşük.
    // -------------------------------------------------------------------------
    reg sync_ff1, sync_ff2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff1 <= 1'b1;
            sync_ff2 <= 1'b1;
        end else begin
            sync_ff1 <= btn_n;
            sync_ff2 <= sync_ff1;
        end
    end

    // Aktif-düşük girişi aktif-yüksek mantığa çevir: 1 = basılı
    wire key_raw = ~sync_ff2;

    // -------------------------------------------------------------------------
    // 2) Sayaç tabanlı debounce
    // -------------------------------------------------------------------------
    reg [COUNTER_WIDTH-1:0] counter;
    reg                     key_stable;
    reg                     key_stable_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            counter      <= '0;
            key_stable   <= 1'b0;
            key_stable_d <= 1'b0;
        end else begin
            key_stable_d <= key_stable;

            if (key_raw != key_stable) begin
                if (counter >= (DEBOUNCE_LIMIT - 1)) begin
                    key_stable <= key_raw;
                    counter    <= '0;
                end else begin
                    counter <= counter + 1'b1;
                end
            end else begin
                counter <= '0;
            end
        end
    end

    // -------------------------------------------------------------------------
    // 3) Çıkış: 0→1 geçişinde 1 clock pulse
    // -------------------------------------------------------------------------
    assign btn_pulse = key_stable & ~key_stable_d;

endmodule

`default_nettype wire
