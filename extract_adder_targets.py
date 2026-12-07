#!/usr/bin/env python3
"""
extract_adder_targets.py
Extracts ALL exact adder DUT essential bits (EBD=1) across every CLB column & word
occupied by dut_inst in top.ll + top.ebd, plus any dut_inst LL latch bits.
Accounts for the UltraScale+ EBD 118-word prefix (1 dummy frame + 25 pipeline words).
"""

import os
import re


EBD_PREFIX_WORDS = 118


def main():
    ll_path = r"C:\Project\ZYNQ_test\fault-9eg\fault-9eg.runs\impl_1\top.ll"
    ebd_path = r"C:\Project\ZYNQ_test\fault-9eg\fault-9eg.runs\impl_1\top.ebd"
    app_dir = r"C:\Project\ZYNQ_test\fault-9eg\fault-test-ps\application"
    header_path = os.path.join(app_dir, "ebd_table.h")

    # 1. Parse all dut_inst entries from top.ll to find every (column_base_frame, word)
    col_words = {}
    adder_bits = []
    with open(ll_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            if "Net=dut_inst/" not in line:
                continue
            m = re.search(
                r"Bit\s+(\d+)\s+0x[0-9a-fA-F]+\s+\d+\s+\w+\s+\d+\s+Block=(\S+)\s+Latch=(\S+)\s+Net=(\S+)",
                line,
            )
            if not m:
                continue
            bit_idx = int(m.group(1))
            slice_name = m.group(2)
            latch = m.group(3)
            net_name = m.group(4)
            f_idx = bit_idx // (93 * 32)
            offset = bit_idx % (93 * 32)
            w_idx = offset // 32
            b_idx = offset % 32
            lfa = (f_idx << 12) | (w_idx << 5) | b_idx

            base_frame = f_idx - 12  # CLE FF latch is minor=12 -> column spans minor 0..15
            col_words.setdefault(base_frame, set()).add(w_idx)

            adder_bits.append({
                "net": net_name,
                "slice": slice_name,
                "latch": latch,
                "frame": f_idx,
                "word": w_idx,
                "bit": b_idx,
                "lfa": lfa,
            })

    if not col_words:
        raise RuntimeError("No dut_inst entries found in top.ll")

    # 2. Load EBD words
    ebd_words = []
    with open(ebd_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            s = line.strip()
            if len(s) == 32 and (s[0] == "0" or s[0] == "1"):
                ebd_words.append(s)

    # 3. Extract ALL EBD=1 bits across every (column, word) occupied by dut_inst
    targets = []
    seen = set()
    for base_frame, ws in sorted(col_words.items()):
        for lfa in range(base_frame, base_frame + 16):
            for w in sorted(ws):
                s = ebd_words[(lfa * 93 + w) + EBD_PREFIX_WORDS]
                for b in range(32):
                    if s[31 - b] == "1":
                        far = (lfa << 12) | (w << 5) | b
                        if far not in seen:
                            seen.add(far)
                            targets.append((far, lfa, w, b, f"EBD minor={lfa - base_frame}"))

    # 4. Append any dut_inst LL latch bits not already in EBD=1
    for ab in adder_bits:
        if ab["lfa"] not in seen:
            seen.add(ab["lfa"])
            targets.append((
                ab["lfa"],
                ab["frame"],
                ab["word"],
                ab["bit"],
                f"LL {ab['net']} {ab['slice']} {ab['latch']}",
            ))

    with open(header_path, "w", encoding="utf-8") as f:
        f.write("/**\n")
        f.write(" * @file    ebd_table.h\n")
        f.write(" * @brief   Full DUT Essential Bits (EBD=1) & LL Target Table for Adder DUT (fault-9eg)\n")
        f.write(" */\n\n")
        f.write("#ifndef EBD_TABLE_H\n#define EBD_TABLE_H\n\n#include <stdint.h>\n\n")
        f.write("struct PBlockTarget {\n    uint32_t far;\n    uint16_t frame;\n    uint8_t  word;\n    uint8_t  bit;\n};\n\n")
        f.write(f"constexpr uint32_t ALL_TARGET_COUNT = {len(targets)};\n")
        f.write("static const PBlockTarget ALL_TARGETS[ALL_TARGET_COUNT] = {\n")
        for idx, (far, frm, w, b, comment) in enumerate(targets):
            comma = "," if idx + 1 < len(targets) else ""
            f.write(f"    {{0x{far:08X}U, {frm}, {w}, {b}}}{comma} // {comment}\n")
        f.write("};\n\n#endif // EBD_TABLE_H\n")

    print(f"Generated {len(targets)} targets in {header_path}")


if __name__ == "__main__":
    main()
