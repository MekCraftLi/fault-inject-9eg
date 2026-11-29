#!/usr/bin/env python3
"""
extract_adder_targets.py
Extracts exact adder configuration targets from top.ll and top.ebd for fault-9eg.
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

    # 1. Parse direct adder net bits from top.ll
    adder_bits = []
    with open(ll_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            if "Net=dut_inst/result[" in line:
                m = re.search(
                    r"Bit\s+(\d+)\s+0x[0-9a-fA-F]+\s+\d+\s+\w+\s+\d+\s+Block=(\S+)\s+Latch=(\S+)\s+Net=dut_inst/result\[(\d+)\]",
                    line,
                )
                if m:
                    bit_idx = int(m.group(1))
                    slice_name = m.group(2)
                    latch = m.group(3)
                    res_idx = int(m.group(4))
                    f_idx = bit_idx // (93 * 32)
                    offset = bit_idx % (93 * 32)
                    w_idx = offset // 32
                    b_idx = offset % 32
                    lfa = (f_idx << 12) | (w_idx << 5) | b_idx
                    adder_bits.append({
                        "res_idx": res_idx,
                        "slice": slice_name,
                        "latch": latch,
                        "frame": f_idx,
                        "word": w_idx,
                        "bit": b_idx,
                        "lfa": lfa,
                    })

    adder_bits.sort(key=lambda x: x["res_idx"])
    if not adder_bits:
        raise RuntimeError("No dut_inst/result[*] entries found in top.ll")

    base_frame = adder_bits[0]["frame"] - 12  # CLE minor=12 for FF latch -> minor 0..15
    target_words = sorted(set(x["word"] for x in adder_bits))[:2]

    # 2. Load EBD words
    ebd_words = []
    with open(ebd_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            s = line.strip()
            if len(s) == 32 and (s[0] == "0" or s[0] == "1"):
                ebd_words.append(s)

    # 3. Extract 3 essential bits per minor frame + 16 LL bits
    targets = []
    seen = set()
    for lfa in range(base_frame, base_frame + 16):
        picked = 0
        for w in target_words:
            s = ebd_words[(lfa * 93 + w) + EBD_PREFIX_WORDS]
            for b in range(32):
                if s[31 - b] == "1":
                    far = (lfa << 12) | (w << 5) | b
                    if far not in seen:
                        seen.add(far)
                        targets.append((far, lfa, w, b, f"EBD minor={lfa - base_frame}"))
                        picked += 1
                        if picked >= 3:
                            break
            if picked >= 3:
                break

    for ab in adder_bits[:16]:
        if ab["lfa"] not in seen:
            seen.add(ab["lfa"])
            targets.append((
                ab["lfa"],
                ab["frame"],
                ab["word"],
                ab["bit"],
                f"LL result[{ab['res_idx']}] {ab['slice']} {ab['latch']}",
            ))

    with open(header_path, "w", encoding="utf-8") as f:
        f.write("/**\n")
        f.write(" * @file    ebd_table.h\n")
        f.write(" * @brief   Authentic PBlock Essential Bits & LL Target Table for Adder DUT (fault-9eg)\n")
        f.write(" */\n\n")
        f.write("#ifndef EBD_TABLE_H\n#define EBD_TABLE_H\n\n#include <stdint.h>\n\n")
        f.write("struct PBlockTarget {\n    uint32_t far;\n    uint16_t frame;\n    uint8_t  word;\n    uint8_t  bit;\n};\n\n")
        f.write(f"constexpr uint32_t ALL_TARGET_COUNT = {len(targets)};\n")
        f.write("static const PBlockTarget ALL_TARGETS[ALL_TARGET_COUNT] = {\n")
        for i, (far, lfa, w, b, note) in enumerate(targets):
            comma = "," if i + 1 < len(targets) else ""
            f.write(f"    {{0x{far:08X}U, {lfa}, {w}, {b}}}{comma} // {note}\n")
        f.write("};\n\n#endif // EBD_TABLE_H\n")

    print(f"Generated {len(targets)} targets in {header_path}")


if __name__ == "__main__":
    main()
