module error_corrector (
    input  logic [15:0] received,
    input  logic [4:0]  syndrome,
    output logic [15:0] corrected,
    output logic [1:0]  error_status // 00=yok, 01=1bit duzeltildi, 10=2bit algilandi
);

    logic [3:0] error_pos;
    logic       overall_parity;

    assign error_pos      = syndrome[3:0]; // s8,s4,s2,s1
    assign overall_parity = syndrome[4];   // s0

    always_comb begin
        corrected    = received;
        error_status = 2'b00;

        if (error_pos == 4'd0 && !overall_parity) begin
            // Hata yok
            error_status = 2'b00;
        end
        else if (error_pos == 4'd0 && overall_parity) begin
            // Sadece overall parity bitinde hata (pozisyon 0)
            corrected[0] = ~received[0];
            error_status = 2'b01;
        end
        else if (overall_parity) begin
            // Tek bit hata -> duzelt
            corrected[error_pos] = ~received[error_pos];
            error_status = 2'b01;
        end
        else begin
            // Cift bit hata -> duzeltilemez
            error_status = 2'b10;
        end
    end

endmodule
