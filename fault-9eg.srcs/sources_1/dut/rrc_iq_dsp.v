`timescale 1ns / 1ps

// =============================================================================
// 33-tap Transposed-Form Matched Filter mapped to UltraScale+ DSP48E2
// Coefficients: mch_flt_mat(3, :) quantized to Q1.15
// Input : signed 16-bit Q1.14
// Output: signed 32-bit Q3.28 (acc[32:1]), latency = 2 cycles
// Note  : Synchronous reset is used intentionally so Vivado absorbs MREG/PREG
//         and PCOUT->PCIN cascade chains cleanly into DSP48E2 primitives.
// =============================================================================
(* use_dsp = "yes" *)
module rrc_fir33_dsp (
    input  wire               clk,
    input  wire               reset,
    input  wire               clk_enable,
    input  wire               syncReset,
    input  wire               validIn,
    input  wire signed [15:0] dataIn,
    output wire               validOut,
    output wire signed [31:0] dataOut
);
    localparam signed [15:0] H_T00 =  16'sd34; // h[32]
    localparam signed [15:0] H_T01 = -16'sd131; // h[31]
    localparam signed [15:0] H_T02 =  16'sd92; // h[30]
    localparam signed [15:0] H_T03 =  16'sd27; // h[29]
    localparam signed [15:0] H_T04 = -16'sd175; // h[28]
    localparam signed [15:0] H_T05 =  16'sd222; // h[27]
    localparam signed [15:0] H_T06 =  16'sd56; // h[26]
    localparam signed [15:0] H_T07 = -16'sd369; // h[25]
    localparam signed [15:0] H_T08 =  16'sd306; // h[24]
    localparam signed [15:0] H_T09 = -16'sd42; // h[23]
    localparam signed [15:0] H_T10 = -16'sd682; // h[22]
    localparam signed [15:0] H_T11 =  16'sd1602; // h[21]
    localparam signed [15:0] H_T12 =  16'sd451; // h[20]
    localparam signed [15:0] H_T13 = -16'sd5459; // h[19]
    localparam signed [15:0] H_T14 =  16'sd2336; // h[18]
    localparam signed [15:0] H_T15 =  16'sd25227; // h[17]
    localparam signed [15:0] H_T16 =  16'sd31107; // h[16]
    localparam signed [15:0] H_T17 =  16'sd10525; // h[15]
    localparam signed [15:0] H_T18 = -16'sd5140; // h[14]
    localparam signed [15:0] H_T19 = -16'sd1933; // h[13]
    localparam signed [15:0] H_T20 =  16'sd2097; // h[12]
    localparam signed [15:0] H_T21 = -16'sd66; // h[11]
    localparam signed [15:0] H_T22 = -16'sd517; // h[10]
    localparam signed [15:0] H_T23 =  16'sd423; // h[9]
    localparam signed [15:0] H_T24 = -16'sd195; // h[8]
    localparam signed [15:0] H_T25 = -16'sd196; // h[7]
    localparam signed [15:0] H_T26 =  16'sd291; // h[6]
    localparam signed [15:0] H_T27 = -16'sd66; // h[5]
    localparam signed [15:0] H_T28 = -16'sd102; // h[4]
    localparam signed [15:0] H_T29 =  16'sd141; // h[3]
    localparam signed [15:0] H_T30 = -16'sd77; // h[2]
    localparam signed [15:0] H_T31 = -16'sd58; // h[1]
    localparam signed [15:0] H_T32 =  16'sd0; // h[0]

    reg signed [15:0] x_reg;
    reg               vld_d0;
    reg               vld_d1;
    reg               vld_d2;

    (* use_dsp = "yes" *) reg signed [31:0] prod [0:32];
    (* use_dsp = "yes" *) reg signed [39:0] acc  [0:32];

    always @(posedge clk) begin
        if (reset || syncReset) begin
            x_reg  <= 16'sd0;
            vld_d0 <= 1'b0;
            vld_d1 <= 1'b0;
            vld_d2 <= 1'b0;
            prod[ 0] <= 32'sd0;
            prod[ 1] <= 32'sd0;
            prod[ 2] <= 32'sd0;
            prod[ 3] <= 32'sd0;
            prod[ 4] <= 32'sd0;
            prod[ 5] <= 32'sd0;
            prod[ 6] <= 32'sd0;
            prod[ 7] <= 32'sd0;
            prod[ 8] <= 32'sd0;
            prod[ 9] <= 32'sd0;
            prod[10] <= 32'sd0;
            prod[11] <= 32'sd0;
            prod[12] <= 32'sd0;
            prod[13] <= 32'sd0;
            prod[14] <= 32'sd0;
            prod[15] <= 32'sd0;
            prod[16] <= 32'sd0;
            prod[17] <= 32'sd0;
            prod[18] <= 32'sd0;
            prod[19] <= 32'sd0;
            prod[20] <= 32'sd0;
            prod[21] <= 32'sd0;
            prod[22] <= 32'sd0;
            prod[23] <= 32'sd0;
            prod[24] <= 32'sd0;
            prod[25] <= 32'sd0;
            prod[26] <= 32'sd0;
            prod[27] <= 32'sd0;
            prod[28] <= 32'sd0;
            prod[29] <= 32'sd0;
            prod[30] <= 32'sd0;
            prod[31] <= 32'sd0;
            prod[32] <= 32'sd0;
            acc[ 0] <= 40'sd0;
            acc[ 1] <= 40'sd0;
            acc[ 2] <= 40'sd0;
            acc[ 3] <= 40'sd0;
            acc[ 4] <= 40'sd0;
            acc[ 5] <= 40'sd0;
            acc[ 6] <= 40'sd0;
            acc[ 7] <= 40'sd0;
            acc[ 8] <= 40'sd0;
            acc[ 9] <= 40'sd0;
            acc[10] <= 40'sd0;
            acc[11] <= 40'sd0;
            acc[12] <= 40'sd0;
            acc[13] <= 40'sd0;
            acc[14] <= 40'sd0;
            acc[15] <= 40'sd0;
            acc[16] <= 40'sd0;
            acc[17] <= 40'sd0;
            acc[18] <= 40'sd0;
            acc[19] <= 40'sd0;
            acc[20] <= 40'sd0;
            acc[21] <= 40'sd0;
            acc[22] <= 40'sd0;
            acc[23] <= 40'sd0;
            acc[24] <= 40'sd0;
            acc[25] <= 40'sd0;
            acc[26] <= 40'sd0;
            acc[27] <= 40'sd0;
            acc[28] <= 40'sd0;
            acc[29] <= 40'sd0;
            acc[30] <= 40'sd0;
            acc[31] <= 40'sd0;
            acc[32] <= 40'sd0;
        end else if (clk_enable) begin
            x_reg  <= validIn ? dataIn : 16'sd0;
            vld_d0 <= validIn;
            vld_d1 <= vld_d0;
            vld_d2 <= vld_d1;

            prod[ 0] <= x_reg * H_T00;
            prod[ 1] <= x_reg * H_T01;
            prod[ 2] <= x_reg * H_T02;
            prod[ 3] <= x_reg * H_T03;
            prod[ 4] <= x_reg * H_T04;
            prod[ 5] <= x_reg * H_T05;
            prod[ 6] <= x_reg * H_T06;
            prod[ 7] <= x_reg * H_T07;
            prod[ 8] <= x_reg * H_T08;
            prod[ 9] <= x_reg * H_T09;
            prod[10] <= x_reg * H_T10;
            prod[11] <= x_reg * H_T11;
            prod[12] <= x_reg * H_T12;
            prod[13] <= x_reg * H_T13;
            prod[14] <= x_reg * H_T14;
            prod[15] <= x_reg * H_T15;
            prod[16] <= x_reg * H_T16;
            prod[17] <= x_reg * H_T17;
            prod[18] <= x_reg * H_T18;
            prod[19] <= x_reg * H_T19;
            prod[20] <= x_reg * H_T20;
            prod[21] <= x_reg * H_T21;
            prod[22] <= x_reg * H_T22;
            prod[23] <= x_reg * H_T23;
            prod[24] <= x_reg * H_T24;
            prod[25] <= x_reg * H_T25;
            prod[26] <= x_reg * H_T26;
            prod[27] <= x_reg * H_T27;
            prod[28] <= x_reg * H_T28;
            prod[29] <= x_reg * H_T29;
            prod[30] <= x_reg * H_T30;
            prod[31] <= x_reg * H_T31;
            prod[32] <= x_reg * H_T32;

            acc[ 0] <= {{8{prod[ 0][31]}}, prod[ 0]};
            acc[ 1] <= acc[ 0] + {{8{prod[ 1][31]}}, prod[ 1]};
            acc[ 2] <= acc[ 1] + {{8{prod[ 2][31]}}, prod[ 2]};
            acc[ 3] <= acc[ 2] + {{8{prod[ 3][31]}}, prod[ 3]};
            acc[ 4] <= acc[ 3] + {{8{prod[ 4][31]}}, prod[ 4]};
            acc[ 5] <= acc[ 4] + {{8{prod[ 5][31]}}, prod[ 5]};
            acc[ 6] <= acc[ 5] + {{8{prod[ 6][31]}}, prod[ 6]};
            acc[ 7] <= acc[ 6] + {{8{prod[ 7][31]}}, prod[ 7]};
            acc[ 8] <= acc[ 7] + {{8{prod[ 8][31]}}, prod[ 8]};
            acc[ 9] <= acc[ 8] + {{8{prod[ 9][31]}}, prod[ 9]};
            acc[10] <= acc[ 9] + {{8{prod[10][31]}}, prod[10]};
            acc[11] <= acc[10] + {{8{prod[11][31]}}, prod[11]};
            acc[12] <= acc[11] + {{8{prod[12][31]}}, prod[12]};
            acc[13] <= acc[12] + {{8{prod[13][31]}}, prod[13]};
            acc[14] <= acc[13] + {{8{prod[14][31]}}, prod[14]};
            acc[15] <= acc[14] + {{8{prod[15][31]}}, prod[15]};
            acc[16] <= acc[15] + {{8{prod[16][31]}}, prod[16]};
            acc[17] <= acc[16] + {{8{prod[17][31]}}, prod[17]};
            acc[18] <= acc[17] + {{8{prod[18][31]}}, prod[18]};
            acc[19] <= acc[18] + {{8{prod[19][31]}}, prod[19]};
            acc[20] <= acc[19] + {{8{prod[20][31]}}, prod[20]};
            acc[21] <= acc[20] + {{8{prod[21][31]}}, prod[21]};
            acc[22] <= acc[21] + {{8{prod[22][31]}}, prod[22]};
            acc[23] <= acc[22] + {{8{prod[23][31]}}, prod[23]};
            acc[24] <= acc[23] + {{8{prod[24][31]}}, prod[24]};
            acc[25] <= acc[24] + {{8{prod[25][31]}}, prod[25]};
            acc[26] <= acc[25] + {{8{prod[26][31]}}, prod[26]};
            acc[27] <= acc[26] + {{8{prod[27][31]}}, prod[27]};
            acc[28] <= acc[27] + {{8{prod[28][31]}}, prod[28]};
            acc[29] <= acc[28] + {{8{prod[29][31]}}, prod[29]};
            acc[30] <= acc[29] + {{8{prod[30][31]}}, prod[30]};
            acc[31] <= acc[30] + {{8{prod[31][31]}}, prod[31]};
            acc[32] <= acc[31] + {{8{prod[32][31]}}, prod[32]};
        end
    end

    assign validOut = vld_d2;
    assign dataOut  = acc[32][32:1];

endmodule

// =============================================================================
// Dual-Channel (I/Q) 33-tap DSP48E2 Matched Filter Top (DUT / Golden)
// =============================================================================
(* use_dsp = "yes" *)
module rrc_iq_dsp (
    input  wire               clk,
    input  wire               reset,
    input  wire               clk_enable,
    input  wire               syncReset,
    input  wire               validIn,
    input  wire signed [15:0] dataIn_i,
    input  wire signed [15:0] dataIn_q,
    output wire               validOut,
    output wire signed [31:0] dataOut_i,
    output wire signed [31:0] dataOut_q
);
    wire validOut_i;
    wire validOut_q;

    rrc_fir33_dsp u_fir_i (
        .clk       (clk),
        .reset     (reset),
        .clk_enable(clk_enable),
        .syncReset (syncReset),
        .validIn   (validIn),
        .dataIn    (dataIn_i),
        .validOut  (validOut_i),
        .dataOut   (dataOut_i)
    );

    rrc_fir33_dsp u_fir_q (
        .clk       (clk),
        .reset     (reset),
        .clk_enable(clk_enable),
        .syncReset (syncReset),
        .validIn   (validIn),
        .dataIn    (dataIn_q),
        .validOut  (validOut_q),
        .dataOut   (dataOut_q)
    );

    assign validOut = validOut_i & validOut_q;

endmodule
