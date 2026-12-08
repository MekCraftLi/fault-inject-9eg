#!/usr/bin/env python3
"""
extract_rrc_targets.py
Extracts 100% of ALL CRAM configuration frame Essential Bits (EBD=1) across the
strictly isolated contiguous PBlock (pblock_dut: SLICE_X43Y60:SLICE_X51Y239 +
DSP48E2_X8Y24:DSP48E2_X9Y95, EXCLUDE_PLACEMENT=TRUE, CONTAIN_ROUTING=TRUE),
covering DSP48E2 frames + INT interconnect frames + SLICE frames.

Safety guards:
  - Automatically scans top.ll to exclude any non-dut_inst static BRAM frames
    passing through the rectangle (e.g. RAMB36_X6 for ila_inst).
  - Excludes shared clock-spine HCLK words (45..47).

Outputs:
  1. fault-test-ps/bsp/ebd.bin             (4-byte little-endian uint32 LFA array)
  2. fault-test-ps/application/ebd_table.h (compact uint32_t array for direct boot)
"""

import os
import re
import struct


EBD_PREFIX_WORDS = 118
WORDS_PER_FRAME = 93

# Exact verified contiguous PBlock frame bounds (SLICE_X43 .. SLICE_X51 + DSP_X8..X9 + INT)
PBLOCK_CR_RANGES = [
    ("CR1", 9854, 10475),
    ("CR2", 16704, 17325),
    ("CR3", 23554, 24175),
]
HCLK_WORDS = {45, 46, 47}


def main():
    base_dir = os.path.dirname(os.path.abspath(__file__))
    ll_path = os.path.join(base_dir, "fault-9eg.runs", "impl_1", "top.ll")
    ebd_path = os.path.join(base_dir, "fault-9eg.runs", "impl_1", "top.ebd")
    ebd_bin_path = os.path.join(base_dir, "fault-test-ps", "bsp", "ebd.bin")
    header_path = os.path.join(base_dir, "fault-test-ps", "application", "ebd_table.h")

    # 1. Scan top.ll to auto-exclude any non-dut_inst static frames inside PBlock bounds
    excluded_frames = set()
    ll_pat = re.compile(
        r"Bit\s+(\d+)\s+0x[0-9a-fA-F]+\s+\d+\s+\w+\s+\d+\s+Block=(\S+)\s+Latch=\S+\s+Net=(\S+)"
    )
    with open(ll_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            m = ll_pat.search(line)
            if not m:
                continue
            frm = int(m.group(1)) // (WORDS_PER_FRAME * 32)
            blk, net = m.group(2), m.group(3)
            if net.startswith("dut_inst/"):
                continue
            for _, lo, hi in PBLOCK_CR_RANGES:
                if lo <= frm <= hi:
                    # Exclude a safe +/-6 frame window around any static BRAM/block hit
                    for ef in range(max(lo, frm - 6), min(hi, frm + 6) + 1):
                        excluded_frames.add(ef)
    print(f"[PBLOCK-EBD] Auto-excluded {len(excluded_frames)} static-overlap frames: {sorted(excluded_frames)}")

    # 2. Load EBD words
    ebd_words = []
    with open(ebd_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            s = line.strip()
            if len(s) == 32 and (s[0] == "0" or s[0] == "1"):
                ebd_words.append(s)

    # 3. Extract ALL EBD=1 bits (DSP + INT + SLICE) inside the PBlock
    targets = []
    for name, lo, hi in PBLOCK_CR_RANGES:
        cr_cnt = 0
        for frm in range(lo, hi + 1):
            if frm in excluded_frames:
                continue
            for w in range(WORDS_PER_FRAME):
                if w in HCLK_WORDS:
                    continue
                s = ebd_words[(frm * WORDS_PER_FRAME + w) + EBD_PREFIX_WORDS]
                if "1" not in s:
                    continue
                for b in range(32):
                    if s[31 - b] == "1":
                        targets.append((frm << 12) | (w << 5) | b)
                        cr_cnt += 1
        print(f"  {name} frames [{lo}..{hi}]: {cr_cnt} EBD=1 bits")

    print(f"[PBLOCK-EBD] TOTAL full-PBlock (DSP + INT + SLICE) EBD=1 bits: {len(targets)}")

    # 4. Write binary ebd.bin
    os.makedirs(os.path.dirname(ebd_bin_path), exist_ok=True)
    with open(ebd_bin_path, "wb") as fb:
        for lfa in targets:
            fb.write(struct.pack("<I", lfa))
    print(f"[PBLOCK-EBD] Wrote {ebd_bin_path} ({len(targets) * 4} bytes)")

    # 5. Write compact C header ebd_table.h (8 entries per line for fast compilation)
    with open(header_path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("#ifndef EBD_TABLE_H\n#define EBD_TABLE_H\n\n")
        fh.write("#include <stdint.h>\n\n")
        fh.write(f"#define ALL_TARGET_COUNT {len(targets)}U\n\n")
        fh.write("static const uint32_t ALL_TARGET_LFAS[ALL_TARGET_COUNT] = {\n")
        for i in range(0, len(targets), 8):
            chunk = ", ".join(f"0x{v:08X}U" for v in targets[i : i + 8])
            fh.write(f"    {chunk},\n")
        fh.write("};\n\n")
        fh.write("#endif // EBD_TABLE_H\n")
    print(f"[PBLOCK-EBD] Wrote {header_path}")


if __name__ == "__main__":
    main()
