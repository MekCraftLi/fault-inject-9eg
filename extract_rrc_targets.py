#!/usr/bin/env python3
"""
extract_rrc_targets.py
Extracts 100% ALL RRC Matched Filter (dut_inst) Essential Bits (EBD=1) by combining:
  1. rrc_dut_sites.txt (exported from Vivado routed design impl_1): catches ALL occupied
     SLICEs under dut_inst/* including combinational LUT/CARRY8-only slices without FFs,
     and strictly verifies 100% CLEL_R (SLICEL) isolation (0 CLEM / 0 DSP / 0 BRAM).
  2. top.ll: resolves exact CRAM column base frames and cross-verifies SLICE_Y -> Word mapping.
  3. top.ebd: extracts every EBD=1 bit (minus 118-word prefix) and appends any extra LL bits.
"""

import os
import re
from collections import defaultdict


EBD_PREFIX_WORDS = 118
WORDS_PER_FRAME = 93


def slice_y_to_words(y: int):
    """Return the 2 CRAM word indices (0..92) spanned by a 48-bit CLB (SLICE) at row Y."""
    y_mod = y % 60
    pair_idx = y_mod // 2
    base_w = pair_idx * 3 + (3 if y_mod >= 30 else 0)
    if (y_mod % 2) == 0:
        return (base_w, base_w + 1)
    else:
        return (base_w + 1, base_w + 2)


def main():
    base_dir = r"C:\Project\ZYNQ_test\fault-9eg"
    sites_path = os.path.join(base_dir, "rrc_dut_sites.txt")
    ll_path = os.path.join(base_dir, r"fault-9eg.runs\impl_1\top.ll")
    ebd_path = os.path.join(base_dir, r"fault-9eg.runs\impl_1\top.ebd")
    header_path = os.path.join(base_dir, r"fault-test-ps\application\ebd_table.h")

    # 1. Load all routed physical cells under dut_inst/* from Vivado
    if not os.path.exists(sites_path):
        raise FileNotFoundError(f"Missing routed site export: {sites_path}")

    dut_slices = set()  # (x, y)
    site_pat = re.compile(r"site=(SLICE_X(\d+)Y(\d+))\s+\|\s+site_type=(\S+)\s+\|\s+tile=(\S+)\s+\|\s+tile_type=(\S+)")
    cell_count = 0
    with open(sites_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            cell_count += 1
            m = site_pat.search(line)
            if not m:
                raise RuntimeError(f"Unexpected non-SLICE primitive inside dut_inst: {line}")
            site_name, sx, sy, stype, tile_name, ttype = m.groups()
            if stype != "SLICEL" or ttype != "CLEL_R":
                raise RuntimeError(f"Isolation violation! Non-CLEL_R cell in dut_inst: {line}")
            dut_slices.add((int(sx), int(sy)))

    if not dut_slices:
        raise RuntimeError("No SLICEs found in rrc_dut_sites.txt")
    print(f"[RRC-EBD] Verified {cell_count} primitive cells across {len(dut_slices)} pure CLEL_R SLICEs")

    # 2. Parse top.ll for SLICE_X -> base_frame mapping & cross-verify Y->Word formula
    col_base_frames = defaultdict(set)  # x -> set of (f_idx - 12) for matching SLR/CR half
    dut_ll_bits = []
    dut_ll_slices = set()

    ll_pat = re.compile(
        r"Bit\s+(\d+)\s+0x[0-9a-fA-F]+\s+\d+\s+\w+\s+\d+\s+Block=(SLICE_X(\d+)Y(\d+))\s+Latch=(\S+)\s+Net=(\S+)"
    )
    with open(ll_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            m = ll_pat.search(line)
            if not m:
                continue
            bit_idx = int(m.group(1))
            slice_name = m.group(2)
            sx = int(m.group(3))
            sy = int(m.group(4))
            latch = m.group(5)
            net_name = m.group(6)

            f_idx = bit_idx // (WORDS_PER_FRAME * 32)
            offset = bit_idx % (WORDS_PER_FRAME * 32)
            w_idx = offset // 32
            b_idx = offset % 32
            base_frame = f_idx - 12  # CLE FF latch frame is minor=12

            # Store column base frame keyed by (x, cr_row = sy // 60)
            col_base_frames[(sx, sy // 60)].add(base_frame)

            # Verify Y->word formula against real Vivado top.ll data
            expected_ws = slice_y_to_words(sy)
            if w_idx not in expected_ws:
                raise RuntimeError(
                    f"Y->Word formula mismatch at {slice_name} Latch={latch}: "
                    f"top.ll gave w={w_idx}, expected {expected_ws}"
                )

            if net_name.startswith("dut_inst/"):
                dut_ll_slices.add((sx, sy))
                lfa = (f_idx << 12) | (w_idx << 5) | b_idx
                dut_ll_bits.append({
                    "net": net_name,
                    "slice": slice_name,
                    "latch": latch,
                    "frame": f_idx,
                    "word": w_idx,
                    "bit": b_idx,
                    "lfa": lfa,
                })

    print(f"[RRC-EBD] Verified SLICE_Y -> Word formula across all top.ll entries.")
    comb_only_slices = dut_slices - dut_ll_slices
    print(f"[RRC-EBD] dut_inst LL FF slices={len(dut_ll_slices)}, LUT/CARRY8-only slices rescued={len(comb_only_slices)}")

    # Resolve every occupied (sx, sy) -> exact (base_frame, words)
    col_words = defaultdict(set)
    for (sx, sy) in sorted(dut_slices):
        cr_key = (sx, sy // 60)
        bases = col_base_frames.get(cr_key)
        if not bases:
            raise RuntimeError(
                f"Cannot find base_frame in top.ll for SLICE_X{sx}Y{sy} (CR row {sy // 60}). "
                f"Known keys: {sorted(col_base_frames.keys())[:20]}"
            )
        if len(bases) != 1:
            raise RuntimeError(f"Ambiguous base frames for {cr_key}: {bases}")
        bf = next(iter(bases))
        w0, w1 = slice_y_to_words(sy)
        col_words[bf].add(w0)
        col_words[bf].add(w1)

    for bf, ws in sorted(col_words.items()):
        print(f"  Column base_frame={bf} (0x{bf:04X}): {len(ws)} words [{min(ws)}..{max(ws)}]")

    # 3. Load EBD words
    ebd_words = []
    with open(ebd_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            s = line.strip()
            if len(s) == 32 and (s[0] == "0" or s[0] == "1"):
                ebd_words.append(s)

    # 4. Extract ALL EBD=1 bits across all 16 minor frames x occupied words
    targets = []
    seen = set()
    for base_frame, ws in sorted(col_words.items()):
        for frm in range(base_frame, base_frame + 16):
            minor = frm - base_frame
            for w in sorted(ws):
                s = ebd_words[(frm * WORDS_PER_FRAME + w) + EBD_PREFIX_WORDS]
                for b in range(32):
                    if s[31 - b] == "1":
                        far = (frm << 12) | (w << 5) | b
                        if far not in seen:
                            seen.add(far)
                            targets.append((far, frm, w, b, minor, f"EBD minor={minor}"))

    # 5. Append any dut_inst LL latch bits not already marked EBD=1
    extra_ll = 0
    for ab in dut_ll_bits:
        if ab["lfa"] not in seen:
            seen.add(ab["lfa"])
            extra_ll += 1
            targets.append((
                ab["lfa"],
                ab["frame"],
                ab["word"],
                ab["bit"],
                12,
                f"LL {ab['net']} {ab['slice']} {ab['latch']}",
            ))

    print(f"[RRC-EBD] Total targets={len(targets)} (EBD=1: {len(targets) - extra_ll}, extra LL: {extra_ll})")

    with open(header_path, "w", encoding="utf-8") as f:
        f.write("/**\n")
        f.write(" * @file    ebd_table.h\n")
        f.write(" * @brief   Full RRC Matched Filter DUT Essential Bits (DCP+LL+EBD)\n")
        f.write(" */\n\n")
        f.write("#ifndef EBD_TABLE_H\n#define EBD_TABLE_H\n\n#include <stdint.h>\n\n")
        f.write("struct PBlockTarget {\n    uint32_t far;\n    uint16_t frame;\n    uint8_t  word;\n    uint8_t  bit;\n    uint8_t  minor;\n};\n\n")
        f.write(f"constexpr uint32_t ALL_TARGET_COUNT = {len(targets)}U;\n")
        f.write("static const PBlockTarget ALL_TARGETS[ALL_TARGET_COUNT] = {\n")
        for idx, (far, frm, w, b, minor, comment) in enumerate(targets):
            comma = "," if idx + 1 < len(targets) else ""
            f.write(f"    {{0x{far:08X}U, {frm}, {w}, {b}, {minor}}}{comma} // {comment}\n")
        f.write("};\n\n#endif // EBD_TABLE_H\n")

    print(f"[RRC-EBD] Generated {header_path}")


if __name__ == "__main__":
    main()
