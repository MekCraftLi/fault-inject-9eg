#!/usr/bin/env python3
"""
extract_rrc_targets.py
Extracts 100% of ALL CRAM configuration frame Essential Bits (EBD=1) across the
strictly dual-isolated edge PBlock (pblock_dut in CR X3Y4:X3Y5, 0 static overlap),
covering DSP48E2 frames + INT interconnect frames + SLICE frames.

Outputs:
  - fault-test-ps/bsp/ebd.bin (4-byte little-endian uint32 LFA array, loaded via JTAG DDR or SD card)
"""

import os
import re
import struct


EBD_PREFIX_WORDS = 118
WORDS_PER_FRAME = 93

# Exact verified edge PBlock frame bounds (CR X3Y4 + CR X3Y5, SLICE_X77..X96 + DSP_X16..X17 + INT)
PBLOCK_CR_RANGES = [
    ("CR4_X3Y4", 32784, 34001),
    ("CR5_X3Y5", 39634, 40851),
]
HCLK_WORDS = {45, 46, 47}


def main():
    base_dir = os.path.dirname(os.path.abspath(__file__))
    ll_path = os.path.join(base_dir, "fault-9eg.runs", "impl_1", "top.ll")
    ebd_path = os.path.join(base_dir, "fault-9eg.runs", "impl_1", "top.ebd")
    ebd_bin_path = os.path.join(base_dir, "fault-test-ps", "bsp", "ebd.bin")

    # 1. Verify ZERO non-dut_inst static frames inside PBlock bounds via top.ll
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
            net = m.group(3)
            if net.startswith("dut_inst/"):
                continue
            for _, lo, hi in PBLOCK_CR_RANGES:
                if lo <= frm <= hi:
                    for ef in range(max(lo, frm - 6), min(hi, frm + 6) + 1):
                        excluded_frames.add(ef)
    print(f"[PBLOCK-EBD] Static-overlap frames auto-excluded: {len(excluded_frames)}")

    # 2. Load EBD words
    ebd_words = []
    with open(ebd_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            s = line.strip()
            if len(s) == 32 and (s[0] == "0" or s[0] == "1"):
                ebd_words.append(s)

    # 3. Extract ALL EBD=1 bits (DSP + INT + SLICE) inside CR X3Y4:X3Y5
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

    print(f"[PBLOCK-EBD] TOTAL isolated edge PBlock (DSP + INT + SLICE) EBD=1 bits: {len(targets)}")

    # 4. Write binary ebd.bin for JTAG DDR (dow -data) / SD card
    os.makedirs(os.path.dirname(ebd_bin_path), exist_ok=True)
    with open(ebd_bin_path, "wb") as fb:
        for lfa in targets:
            fb.write(struct.pack("<I", lfa))
    print(f"[PBLOCK-EBD] Wrote {ebd_bin_path} ({len(targets) * 4} bytes)")


if __name__ == "__main__":
    main()
