#!/usr/bin/env python3
"""
extract_adder_targets.py
Extracts exact adder configuration targets from top.ll and top.ebd for fault-9eg.
"""

import os
import re
import struct

def main():
    ll_path = r"C:\Project\ZYNQ_test\fault-9eg\fault-9eg.runs\impl_1\top.ll"
    ebd_path = r"C:\Project\ZYNQ_test\fault-9eg\fault-9eg.runs\impl_1\top.ebd"
    app_dir = r"C:\Project\ZYNQ_test\fault-9eg\fault-test-ps\application"
    header_path = os.path.join(app_dir, "ebd_table.h")

    # 1. Parse direct adder net bits from top.ll
    adder_bits = []
    with open(ll_path, "r") as f:
        for line in f:
            if "dut_inst/result[" in line:
                m = re.search(r"Bit\s+(\d+)\s+0x[0-9a-fA-F]+\s+\d+\s+\w+\s+\d+\s+Block=(SLICE_X\d+Y\d+)\s+Latch=(\w+)\s+Net=dut_inst/result\[(\d+)\]", line)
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
                        "lfa": lfa
                    })

    adder_bits.sort(key=lambda x: x["res_idx"])
    print(f"Extracted {len(adder_bits)} direct adder result bits from top.ll:")
    for ab in adder_bits[:5]:
        print(f"  result[{ab['res_idx']}]: Frame {ab['frame']}, Word {ab['word']}, Bit {ab['bit']} -> LFA 0x{ab['lfa']:08X}")

    # 2. Extract all essential bits of Frame 16700 from top.ebd
    target_frame = 16700
    frame_eb_targets = []
    with open(ebd_path, "r") as f:
        wordCnt = 0
        for line in f:
            line = line.strip()
            if len(line) == 32 and all(c in '01' for c in line):
                f_idx = wordCnt // 93
                w_idx = wordCnt % 93
                if f_idx == target_frame:
                    for b_idx in range(32):
                        if line[31 - b_idx] == '1':
                            lfa = (f_idx << 12) | (w_idx << 5) | b_idx
                            frame_eb_targets.append({
                                "frame": f_idx,
                                "word": w_idx,
                                "bit": b_idx,
                                "lfa": lfa
                            })
                elif f_idx > target_frame:
                    break
                wordCnt += 1

    print(f"Extracted {len(frame_eb_targets)} essential bits in Frame {target_frame} from top.ebd.")

    # 3. Write ebd_table.h for C++
    with open(header_path, "w", encoding="utf-8") as f:
        f.write("/**\n")
        f.write(" * @file    ebd_table.h\n")
        f.write(" * @brief   Authentic PBlock Essential Bits Target Table for Adder DUT (fault-9eg)\n")
        f.write(" */\n\n")
        f.write("#ifndef EBD_TABLE_H\n")
        f.write("#define EBD_TABLE_H\n\n")
        f.write("#include <stdint.h>\n\n")
        f.write("struct PBlockTarget {\n")
        f.write("    uint32_t far;   // Linear Frame Address (LFA)\n")
        f.write("    uint16_t frame;\n")
        f.write("    uint8_t  word;\n")
        f.write("    uint8_t  bit;\n")
        f.write("};\n\n")

        # Table 1: Direct Adder 32-bit targets
        f.write(f"constexpr uint32_t ADDER_NET_TARGET_COUNT = {len(adder_bits)};\n")
        f.write(f"static const PBlockTarget ADDER_NET_TARGETS[ADDER_NET_TARGET_COUNT] = {{\n")
        for t in adder_bits:
            f.write(f"    {{0x{t['lfa']:08X}U, {t['frame']}, {t['word']}, {t['bit']}}}, // result[{t['res_idx']}]\n")
        f.write("};\n\n")

        # Table 2: All 324 essential bits of Frame 16700
        f.write(f"constexpr uint32_t FRAME_16700_EBD_COUNT = {len(frame_eb_targets)};\n")
        f.write(f"static const PBlockTarget FRAME_16700_TARGETS[FRAME_16700_EBD_COUNT] = {{\n")
        for t in frame_eb_targets:
            f.write(f"    {{0x{t['lfa']:08X}U, {t['frame']}, {t['word']}, {t['bit']}}},\n")
        f.write("};\n\n")

        f.write("#endif // EBD_TABLE_H\n")

    print(f"Successfully generated {header_path}!")

if __name__ == "__main__":
    main()
