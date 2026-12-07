#!/usr/bin/env python3
"""
Generate 33-tap I/Q DSP48E2 Matched Filter RTL (rrc_iq_dsp.v) and
bit-exact fixed-point test vectors (rrc_vectors.h) from mch_flt_mat.mat (row 3).

Matches user's MATLAB simulation script:
  - filter_order = 32 (33 taps), os = 2, rolloff = 0.35, sqrt RRC Tx shaping
  - QPSK modulation, sig_len = 100 complex samples (50 symbols), sigma = 0.1
  - Rx matched filter: mch_flt_mat(3, :) applied to both I and Q channels
  - Fixed-point format:
      * Coefs: Q1.15 (int16)
      * Input I/Q: Q1.14 (int16), packed as {I[15:0], Q[15:0]} in 32-bit stim_mem
      * Output I/Q: Q3.28 (int32), exact (acc_q29 >> 1) arithmetic right shift
"""

import os
import math
import numpy as np
import scipy.io as sio


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAT_PATH = os.path.join(ROOT, "scripts", "matlab", "mch_flt_mat.mat")
RTL_PATH = os.path.join(ROOT, "fault-9eg.srcs", "sources_1", "dut", "rrc_iq_dsp.v")
HDR_PATH = os.path.join(ROOT, "fault-test-ps", "application", "rrc_vectors.h")


def rrc_tx_taps(order: int = 32, os_factor: int = 2, beta: float = 0.35) -> np.ndarray:
    """Equivalent to MATLAB firrcos(32, 1, 0.35, 2*2, 'rolloff', 'sqrt') normalized to unit norm."""
    # firrcos(N, Fc=1, R=0.35, Fs=4, 'rolloff', 'sqrt'):
    # Symbol period T = 1 / (2*Fc) = 0.5, sample period Ts = 1/Fs = 0.25 => sps = T/Ts = 2
    sps = os_factor
    n = np.arange(-order // 2, order // 2 + 1, dtype=np.float64)
    t = n / float(sps)
    h = np.zeros_like(t)
    for idx, ti in enumerate(t):
        if abs(ti) < 1e-12:
            h[idx] = 1.0 - beta + 4.0 * beta / math.pi
        elif abs(abs(4.0 * beta * ti) - 1.0) < 1e-12:
            h[idx] = (beta / math.sqrt(2.0)) * (
                (1.0 + 2.0 / math.pi) * math.sin(math.pi / (4.0 * beta))
                + (1.0 - 2.0 / math.pi) * math.cos(math.pi / (4.0 * beta))
            )
        else:
            num = math.sin(math.pi * ti * (1.0 - beta)) + 4.0 * beta * ti * math.cos(
                math.pi * ti * (1.0 + beta)
            )
            den = math.pi * ti * (1.0 - (4.0 * beta * ti) ** 2)
            h[idx] = num / den
    h = h / np.linalg.norm(h)
    return h


def fixed_fir_q28(x_q14: np.ndarray, coef_q15: np.ndarray) -> np.ndarray:
    """Bit-exact model of transposed 33-tap DSP FIR: acc[k] = sum(x[n-m]*h[m]), out = acc >> 1."""
    n_taps = len(coef_q15)
    out = np.zeros(len(x_q14), dtype=np.int64)
    for n in range(len(x_q14)):
        acc = 0
        for m in range(n_taps):
            if n - m >= 0:
                acc += int(x_q14[n - m]) * int(coef_q15[m])
        # Verilog arithmetic right shift by 1: acc[32:1]
        out[n] = acc >> 1
    return out.astype(np.int32)


def generate_rtl(coef_q15: np.ndarray) -> str:
    n_taps = len(coef_q15)
    coef_lines = []
    for k in range(n_taps):
        # Transposed form tap k uses coef[n_taps - 1 - k]
        c_val = int(coef_q15[n_taps - 1 - k])
        sign = "-" if c_val < 0 else " "
        coef_lines.append(
            f"    localparam signed [15:0] H_T{k:02d} = {sign}16'sd{abs(c_val)}; // h[{n_taps - 1 - k}]"
        )

    tap_lines = []
    for k in range(n_taps):
        tap_lines.append(f"            prod[{k:2d}] <= x_reg * H_T{k:02d};")

    acc_lines = ["            acc[ 0] <= {{8{prod[ 0][31]}}, prod[ 0]};"]
    for k in range(1, n_taps):
        acc_lines.append(
            f"            acc[{k:2d}] <= acc[{k-1:2d}] + {{{{8{{prod[{k:2d}][31]}}}}, prod[{k:2d}]}};"
        )

    reset_prod = "\n".join(f"            prod[{k:2d}] <= 32'sd0;" for k in range(n_taps))
    reset_acc = "\n".join(f"            acc[{k:2d}] <= 40'sd0;" for k in range(n_taps))

    return f"""`timescale 1ns / 1ps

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
{chr(10).join(coef_lines)}

    reg signed [15:0] x_reg;
    reg               vld_d0;
    reg               vld_d1;
    reg               vld_d2;

    (* use_dsp = "yes" *) reg signed [31:0] prod [0:{n_taps-1}];
    (* use_dsp = "yes" *) reg signed [39:0] acc  [0:{n_taps-1}];

    always @(posedge clk) begin
        if (reset || syncReset) begin
            x_reg  <= 16'sd0;
            vld_d0 <= 1'b0;
            vld_d1 <= 1'b0;
            vld_d2 <= 1'b0;
{reset_prod}
{reset_acc}
        end else if (clk_enable) begin
            x_reg  <= validIn ? dataIn : 16'sd0;
            vld_d0 <= validIn;
            vld_d1 <= vld_d0;
            vld_d2 <= vld_d1;

{chr(10).join(tap_lines)}

{chr(10).join(acc_lines)}
        end
    end

    assign validOut = vld_d2;
    assign dataOut  = acc[{n_taps-1}][32:1];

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
"""


def fmt_int_array(arr, per_line=8, fmt="{:d}"):
    lines = []
    for i in range(0, len(arr), per_line):
        chunk = ", ".join(fmt.format(int(v)) for v in arr[i : i + per_line])
        lines.append("    " + chunk)
    return ",\n".join(lines)


def main():
    mat = sio.loadmat(MAT_PATH)["mch_flt_mat"]
    mf_coef = mat[2, :].astype(np.float64)  # MATLAB row 3 (1-based)
    assert len(mf_coef) == 33

    coef_q15 = np.round(mf_coef * 32768.0).astype(np.int32)
    assert coef_q15.min() >= -32768 and coef_q15.max() <= 32767

    # Reproduce MATLAB script with deterministic seed
    rng = np.random.default_rng(20261208)
    filter_order = 32
    os_factor = 2
    sig_len = 100
    flush_len = 28
    total_valid = sig_len + flush_len  # 128 samples (fits 128-entry BRAM)
    sigma = 0.1

    tx_coef = rrc_tx_taps(filter_order, os_factor, 0.35)
    raw_bits = rng.integers(0, 2, size=sig_len)
    tx_sym_i = 1 - 2 * raw_bits[0::2]  # +1 / -1 (50 symbols)
    tx_sym_q = 1 - 2 * raw_bits[1::2]  # +1 / -1 (50 symbols)
    mod_sig = (tx_sym_i + 1j * tx_sym_q) / math.sqrt(2.0)

    up_sig = np.zeros(sig_len, dtype=np.complex128)
    up_sig[0::2] = mod_sig

    # MATLAB filter(norm_flt_coef, 1, up_sig, zeros(1,32))
    sf_sig = np.convolve(up_sig, tx_coef)[:sig_len]

    mean_power = float(np.mean(np.abs(sf_sig) ** 2))
    noise = (
        sigma
        * math.sqrt(mean_power)
        / math.sqrt(2.0)
        * (rng.standard_normal(sig_len) + 1j * rng.standard_normal(sig_len))
    )
    rx_sig = sf_sig + noise
    in_snr_db = 10.0 * math.log10(mean_power / float(np.mean(np.abs(noise) ** 2)))

    # Quantize Set 0 (clean) and Set 1 (AWGN sigma=0.1) to Q1.14
    def quant_q14(z):
        qi = np.clip(np.round(z.real * 16384.0), -32768, 32767).astype(np.int16)
        qq = np.clip(np.round(z.imag * 16384.0), -32768, 32767).astype(np.int16)
        return qi, qq

    s0_i, s0_q = quant_q14(sf_sig)
    s1_i, s1_q = quant_q14(rx_sig)

    # Zero-padded input stream of length 128 (100 samples + 28 flush zeros)
    pad = np.zeros(flush_len, dtype=np.int16)
    g0_i = fixed_fir_q28(np.concatenate([s0_i, pad]), coef_q15)
    g0_q = fixed_fir_q28(np.concatenate([s0_q, pad]), coef_q15)
    g1_i = fixed_fir_q28(np.concatenate([s1_i, pad]), coef_q15)
    g1_q = fixed_fir_q28(np.concatenate([s1_q, pad]), coef_q15)

    # Find optimal symbol sampling offset (group delay of Tx 16 + Rx ~16 = 32)
    # Search offset in [28..36] maximizing correlation with tx_sym_i/q
    best_off = 32
    best_score = -1.0
    num_syms = 34  # symbols 0..33 => samples offset + 2*k <= 98 (inside valid non-edge region)
    for off in range(28, 37):
        idx = off + os_factor * np.arange(num_syms)
        score = float(
            np.sum(g0_i[idx].astype(np.float64) * tx_sym_i[:num_syms])
            + np.sum(g0_q[idx].astype(np.float64) * tx_sym_q[:num_syms])
        )
        if score > best_score:
            best_score = score
            best_off = off

    idx = best_off + os_factor * np.arange(num_syms)
    s0_sym_err = int(
        np.sum((g0_i[idx] >= 0) != (tx_sym_i[:num_syms] > 0))
        + np.sum((g0_q[idx] >= 0) != (tx_sym_q[:num_syms] > 0))
    )
    s1_sym_err = int(
        np.sum((g1_i[idx] >= 0) != (tx_sym_i[:num_syms] > 0))
        + np.sum((g1_q[idx] >= 0) != (tx_sym_q[:num_syms] > 0))
    )

    # Compute baseline output SNR of Set 1 vs clean Set 0 (Q28)
    sig_p = float(np.sum(g0_i.astype(np.float64) ** 2 + g0_q.astype(np.float64) ** 2))
    err_p = float(
        np.sum(
            (g1_i.astype(np.float64) - g0_i.astype(np.float64)) ** 2
            + (g1_q.astype(np.float64) - g0_q.astype(np.float64)) ** 2
        )
    )
    out_snr_set1_db = 10.0 * math.log10(sig_p / err_p)

    # Write RTL
    rtl_code = generate_rtl(coef_q15)
    with open(RTL_PATH, "w", encoding="utf-8", newline="\n") as f:
        f.write(rtl_code)

    # Pack stimulus as uint32 {I[15:0], Q[15:0]}
    pack0 = [((int(i) & 0xFFFF) << 16) | (int(q) & 0xFFFF) for i, q in zip(s0_i, s0_q)]
    pack1 = [((int(i) & 0xFFFF) << 16) | (int(q) & 0xFFFF) for i, q in zip(s1_i, s1_q)]

    hdr_code = f"""#ifndef RRC_VECTORS_H
#define RRC_VECTORS_H

// Auto-generated by scripts/gen_dsp_iq_filter.py from scripts/matlab/mch_flt_mat.mat (row 3)
// 33-tap I/Q Matched Filter (DSP48E2), QPSK os=2, sig_len=100, sigma=0.1
// Baseline Set 1 Input SNR  = {in_snr_db:.2f} dB
// Baseline Set 1 Output SNR = {out_snr_set1_db:.2f} dB (vs clean Set 0 output)
// Golden QPSK bit errors: Set 0 = {s0_sym_err}/{num_syms*2}, Set 1 = {s1_sym_err}/{num_syms*2}

#include <stdint.h>

#define RRC_NUM_TAPS          33U
#define RRC_SAMPLE_LEN        {sig_len}U
#define RRC_FLUSH_LEN         {flush_len}U
#define RRC_VALID_OUT_LEN     {total_valid}U
#define RRC_EXEC_CYCLES       136U
#define RRC_SYM_OFFSET        {best_off}U
#define RRC_SYM_STEP          {os_factor}U
#define RRC_NUM_SYMS          {num_syms}U

// Q1.15 filter coefficients from mch_flt_mat(3, :)
static const int16_t RRC_COEF_Q15[RRC_NUM_TAPS] = {{
{fmt_int_array(coef_q15, 8)}
}};

// Transmitted QPSK symbols (+1 / -1) for I and Q
static const int8_t RRC_TX_SYMS_I[RRC_NUM_SYMS] = {{
{fmt_int_array(tx_sym_i[:num_syms], 16)}
}};

static const int8_t RRC_TX_SYMS_Q[RRC_NUM_SYMS] = {{
{fmt_int_array(tx_sym_q[:num_syms], 16)}
}};

// Packed I/Q stimulus words: {{I_Q14[15:0], Q_Q14[15:0]}}
// Set 0: Clean QPSK RRC-shaped signal
static const uint32_t RRC_STIM_IQ_SET0[RRC_SAMPLE_LEN] = {{
{fmt_int_array(pack0, 6, "0x{:08X}U")}
}};

// Set 1: AWGN QPSK signal (sigma = 0.1, Input SNR = {in_snr_db:.2f} dB)
static const uint32_t RRC_STIM_IQ_SET1[RRC_SAMPLE_LEN] = {{
{fmt_int_array(pack1, 6, "0x{:08X}U")}
}};

// Golden Q3.28 outputs (128 valid samples = 100 data + 28 flush)
static const int32_t RRC_GOLDEN_I_Q28_SET0[RRC_VALID_OUT_LEN] = {{
{fmt_int_array(g0_i, 6)}
}};

static const int32_t RRC_GOLDEN_Q_Q28_SET0[RRC_VALID_OUT_LEN] = {{
{fmt_int_array(g0_q, 6)}
}};

static const int32_t RRC_GOLDEN_I_Q28_SET1[RRC_VALID_OUT_LEN] = {{
{fmt_int_array(g1_i, 6)}
}};

static const int32_t RRC_GOLDEN_Q_Q28_SET1[RRC_VALID_OUT_LEN] = {{
{fmt_int_array(g1_q, 6)}
}};

#endif // RRC_VECTORS_H
"""
    with open(HDR_PATH, "w", encoding="utf-8", newline="\n") as f:
        f.write(hdr_code)

    print(f"Generated {RTL_PATH}")
    print(f"Generated {HDR_PATH}")
    print(f"  Input SNR (Set1)  = {in_snr_db:.2f} dB")
    print(f"  Output SNR (Set1) = {out_snr_set1_db:.2f} dB")
    print(f"  Best sym offset   = {best_off}, step = {os_factor}, num_syms = {num_syms}")
    print(f"  Golden sym errors = Set0:{s0_sym_err}, Set1:{s1_sym_err}")
    print(f"  Max |g0_i|={np.max(np.abs(g0_i))}, |g0_q|={np.max(np.abs(g0_q))}")


if __name__ == "__main__":
    main()
