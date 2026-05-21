module syndrome_calc (
    input  logic [15:0] received,
    output logic [4:0]  syndrome  // {s0, s8, s4, s2, s1}
);

    assign syndrome[0] = received[1]  ^ received[3]  ^ received[5]  ^ received[7]  ^
                         received[9]  ^ received[11] ^ received[13] ^ received[15]; // s1

    assign syndrome[1] = received[2]  ^ received[3]  ^ received[6]  ^ received[7]  ^
                         received[10] ^ received[11] ^ received[14] ^ received[15]; // s2

    assign syndrome[2] = received[4]  ^ received[5]  ^ received[6]  ^ received[7]  ^
                         received[12] ^ received[13] ^ received[14] ^ received[15]; // s4

    assign syndrome[3] = received[8]  ^ received[9]  ^ received[10] ^ received[11] ^
                         received[12] ^ received[13] ^ received[14] ^ received[15]; // s8

    assign syndrome[4] = ^received[15:0]; // s0 - overall parity

endmodule
