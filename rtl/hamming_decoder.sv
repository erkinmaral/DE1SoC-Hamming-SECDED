module hamming_decoder (
    input  logic [15:0] corrected,
    output logic [10:0] data_out
);

    // Parity pozisyonlarini (0,1,2,4,8) atla, veri bitlerini cikar
    assign data_out[0]  = corrected[3];
    assign data_out[1]  = corrected[5];
    assign data_out[2]  = corrected[6];
    assign data_out[3]  = corrected[7];
    assign data_out[4]  = corrected[9];
    assign data_out[5]  = corrected[10];
    assign data_out[6]  = corrected[11];
    assign data_out[7]  = corrected[12];
    assign data_out[8]  = corrected[13];
    assign data_out[9]  = corrected[14];
    assign data_out[10] = corrected[15];

endmodule
