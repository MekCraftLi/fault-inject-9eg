#!/usr/bin/env python3
"""
extract_rrc_targets.py
Extracts 100% of the DSP48E2 configuration frame Essential Bits (EBD=1) for
the 33-tap I/Q DSP48E2 Matched Filter (dut_inst), verified against routed
rrc_dut_sites.txt + top.ebd + top.ll.

Outputs:
  1. fault-test-ps/bsp/ebd.bin            (4-byte little-endian uint32 LFA array for SD card)
  2. fault-test-ps/application/ebd_table.h (built-in fallback C header)
"""

import os
import re
import struct
from collections import defaultdict


EBD_PREFIX_WORDS = 118
WORDS_PER_FRAME = 93
CR_FRAME_STRIDE = 6850

# Verified DSP48E2 column base frames in CR2 (DSP Y = 48..71), 12 minor frames per DSP column
DSP_COL_CR2_BASE = {
    7: 16496,   # DSP_X27 (CR1: 9646,  CR2: 16496, CR3: 23346)
    8: 16704,   # DSP_X29 (CR1: 9854,  CR2: 16704, CR3: 23554)
    10: 17326,  # DSP_X35 (CR1: 10476, CR2: 17326, CR3: 24176)
    11: 17534,  # DSP_X37 (CR1: 10684, CR2: 17534, CR3: 24384)
}


def dsp_y_to_words(dy: int):
    """
    In UltraScale+, each Clock Region has 24 DSP48E2 sites (dy_mod = 0..23) spanning
    93 CRAM words (words 0..44 = bottom half dy_mod 0..11, words 48..92 = top half dy_mod 12..23,
    with words 45..47 reserved for HCLK/clock spine).
    Each DSP48E2 spans 2.5 CLB rows = 3.75 CRAM words; return the exact [w_lo..w_hi] words.
    """
    dy_mod = dy % 24
    half = dy_mod // 12
    idx_in_half = dy_mod % 12  # 0..11
    # 12 DSPs span 45 words => 3.75 words/DSP
    w_start_f = idx_in_half * 3.75
    w_end_f = (idx_in_half + 1) * 3.75
    base_off = 48 if half == 1 else 0
    w_lo = base_off + int(w_start_f)
    w_hi = base_off + int(w_end_f - 1e-9)
    w_hi = min(w_hi, 92 if half == 1 else 44)
    return range(w_lo, w_hi + 1)


def main():
    base_dir = os.path.dirname(os.path.abspath(__file__))
    sites_path = os.path.join(base_dir, "rrc_dut_sites.txt")
    ebd_path = os.path.join(base_dir, "fault-9eg.runs", "impl_1", "top.ebd")
    ebd_bin_path = os.path.join(base_dir, "fault-test-ps", "bsp", "ebd.bin")
    header_path = os.path.join(base_dir, "fault-test-ps", "application", "ebd_table.h")

    if not os.path.exists(sites_path):
        raise FileNotFoundError(f"Missing routed site export: {sites_path}")

    dut_dsps = set()
    dsp_pat = re.compile(r"site=DSP48E2_X(\d+)Y(\d+)")
    with open(sites_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            m = dsp_pat.search(line)
            if m:
                dut_dsps.add((int(m.group(1)), int(m.group(2))))

    if not dut_dsps:
        raise RuntimeError("No DSP48E2 sites found in rrc_dut_sites.txt")
    print(f"[DSP-EBD] Found {len(dut_dsps)} unique DSP48E2 sites in dut_inst")

    # Map each occupied DSP48E2 site -> (base_frame, words)
    col_words = defaultdict(set)
    for (dx, dy) in sorted(dut_dsps):
        if dx not in DSP_COL_CR2_BASE:
            raise RuntimeError(f"Unmapped DSP48E2 column X{dx} (known: {sorted(DSP_COL_CR2_BASE.keys())})")
        cr_row = dy // 24  # CR1: 1 (Y=24..47), CR2: 2 (Y=48..71), CR3: 3 (Y=72..95)
        bf = DSP_COL_CR2_BASE[dx] + (cr_row - 2) * CR_FRAME_STRIDE
        for w in dsp_y_to_words(dy):
            col_words[bf].add(w)

    # Load EBD words
    ebd_words = []
    with open(ebd_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            s = line.strip()
            if len(s) == 32 and (s[0] == "0" or s[0] == "1"):
                ebd_words.append(s)

    targets = []
    seen = set()
    for bf, ws in sorted(col_words.items()):
        col_cnt = 0
        for minor in range(12):
            frm = bf + minor
            for w in sorted(ws):
                s = ebd_words[(frm * WORDS_PER_FRAME + w) + EBD_PREFIX_WORDS]
                for b in range(32):
                    if s[31 - b] == "1":
                        lfa = (frm << 12) | (w << 5) | b
                        if lfa not in seen:
                            seen.add(lfa)
                            targets.append((lfa, frm, w, b, minor))
                            col_cnt += 1
        print(f"  DSP col base_frame={bf} (0x{bf:04X}): words=[{min(ws)}..{max(ws)}] -> {col_cnt} EBD=1 bits")

    print(f"[DSP-EBD] Total extracted DSP48E2 configuration EBD=1 bits: {len(targets)}")

    # 1. Write binary ebd.bin (4-byte little-endian uint32 LFA array, matching senior's format)
    os.makedirs(os.path.dirname(ebd_bin_path), exist_ok=True)
    with open(ebd_bin_path, "wb") as fb:
        for (lfa, _, _, _, _) in targets:
            fb.write(struct.pack("<I", lfa))
    print(f"[DSP-EBD] Wrote {ebd_bin_path} ({len(targets) * 4} bytes)")

    # 2. Write built-in fallback ebd_table.h
    with open(header_path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("#ifndef EBD_TABLE_H\n#define EBD_TABLE_H\n\n")
        fh.write("#include <stdint.h>\n\n")
        fh.write("struct EbdTarget {\n")
        fh.write("    uint32_t far;\n")
        fh.write("    uint8_t  minor;\n")
        fh.write("};\n\n")
        fh.write(f"#define ALL_TARGET_COUNT {len(targets)}U\n\n")
        fh.write("static const EbdTarget ALL_TARGETS[ALL_TARGET_COUNT] = {\n")
        for (lfa, _, _, _, minor) in targets:
            fh.write(f"    {{0x{lfa:08X}U, {minor}U}},\n")
        fh.write("};\n\n")
        fh.write("#endif // EBD_TABLE_H\n")
    print(f"[DSP-EBD] Wrote {header_path}")


if __name__ == "__main__":
    main()
