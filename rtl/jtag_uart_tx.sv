// ============================================================
// jtag_uart_tx.sv  —  Kişi 4
// GPIO tabanlı UART Transmitter
// 115200 baud, 8N1, 50 MHz clock
// Divisor = 50_000_000 / 115_200 ≈ 434 cycle/bit
//
// codeword (16 bit) aldığında tx_start pulse ile 2 byte gönderir:
//   Byte 1: codeword[15:8]  (MSB byte)
//   Byte 2: codeword[7:0]   (LSB byte)
//
// TX pin → GPIO_0[0] header pini → USB-TTL dönüştürücü → PC
// PC'de: 115200 8N1, her paket = 2 byte (16 bit codeword hex)
// ============================================================
module jtag_uart_tx (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [15:0] codeword,    // gönderilecek veri
    input  logic        tx_start,    // tek cycle'lık gönder sinyali
    output logic        tx_pin,      // seri çıkış (GPIO_0[0])
    output logic        tx_busy      // 1 iken gönderim devam ediyor
);
    localparam integer DIVISOR = 434;  // 50MHz / 115200

    typedef enum logic [2:0] {
        IDLE,
        LOAD,
        START_BIT,
        DATA_BITS,
        STOP_BIT,
        INTER_BYTE   // iki byte arasında 1 bit boşluk
    } state_t;

    state_t      state;
    logic [9:0]  baud_cnt;      // her bit için sayaç (0..DIVISOR-1)
    logic [2:0]  bit_idx;       // kaçıncı data biti gönderiliyor (0..7)
    logic [7:0]  shift_reg;     // gönderilecek byte (LSB first)
    logic        byte_sel;      // 0 = yüksek byte, 1 = düşük byte

    assign tx_busy = (state != IDLE);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            tx_pin    <= 1'b1;   // UART idle = HIGH
            baud_cnt  <= '0;
            bit_idx   <= '0;
            shift_reg <= '0;
            byte_sel  <= 1'b0;
        end else begin
            case (state)

                IDLE: begin
                    tx_pin <= 1'b1;
                    if (tx_start) begin
                        shift_reg <= codeword[15:8];  // önce yüksek byte
                        byte_sel  <= 1'b0;
                        state     <= LOAD;
                    end
                end

                LOAD: begin
                    tx_pin   <= 1'b0;   // start bit (LOW)
                    baud_cnt <= '0;
                    bit_idx  <= '0;
                    state    <= START_BIT;
                end

                START_BIT: begin
                    if (baud_cnt == DIVISOR - 1) begin
                        baud_cnt <= '0;
                        tx_pin   <= shift_reg[0];   // data bit 0 (LSB first)
                        state    <= DATA_BITS;
                    end else
                        baud_cnt <= baud_cnt + 1;
                end

                DATA_BITS: begin
                    if (baud_cnt == DIVISOR - 1) begin
                        baud_cnt <= '0;
                        if (bit_idx == 3'd7) begin
                            tx_pin <= 1'b1;   // stop bit (HIGH)
                            state  <= STOP_BIT;
                        end else begin
                            bit_idx <= bit_idx + 1;
                            tx_pin  <= shift_reg[bit_idx + 1];
                        end
                    end else
                        baud_cnt <= baud_cnt + 1;
                end

                STOP_BIT: begin
                    if (baud_cnt == DIVISOR - 1) begin
                        baud_cnt <= '0;
                        if (!byte_sel) begin
                            // Yüksek byte bitti → düşük byte'a geç
                            shift_reg <= codeword[7:0];
                            byte_sel  <= 1'b1;
                            state     <= INTER_BYTE;
                        end else begin
                            // Her iki byte bitti
                            state <= IDLE;
                        end
                    end else
                        baud_cnt <= baud_cnt + 1;
                end

                INTER_BYTE: begin
                    // Bytes arasında 1 bit boşluk (line HIGH)
                    tx_pin <= 1'b1;
                    if (baud_cnt == DIVISOR - 1) begin
                        baud_cnt <= '0;
                        state    <= LOAD;
                    end else
                        baud_cnt <= baud_cnt + 1;
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule
