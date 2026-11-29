/**
 * @file    ebd_table.h
 * @brief   Authentic PBlock Essential Bits & LL Target Table for Adder DUT (fault-9eg)
 *          Extracted from impl_1/top.ll & impl_1/top.ebd (dut_inst: SLICE_X42Y185..188, LFA 23538..23553)
 *          EBD prefix offset = 118 words (1 dummy frame + 25 pipeline words).
 */

#ifndef EBD_TABLE_H
#define EBD_TABLE_H

#include <stdint.h>

struct PBlockTarget {
    uint32_t far;   // Linear Frame Address (LFA)
    uint16_t frame;
    uint8_t  word;
    uint8_t  bit;
};

constexpr uint32_t ALL_TARGET_COUNT = 64;
static const PBlockTarget ALL_TARGETS[ALL_TARGET_COUNT] = {
    {0x05BF20E0U, 23538, 7, 0}, // EBD minor=0
    {0x05BF20E1U, 23538, 7, 1}, // EBD minor=0
    {0x05BF20E2U, 23538, 7, 2}, // EBD minor=0
    {0x05BF30E0U, 23539, 7, 0}, // EBD minor=1
    {0x05BF30E1U, 23539, 7, 1}, // EBD minor=1
    {0x05BF30E2U, 23539, 7, 2}, // EBD minor=1
    {0x05BF40E0U, 23540, 7, 0}, // EBD minor=2
    {0x05BF40E1U, 23540, 7, 1}, // EBD minor=2
    {0x05BF40E2U, 23540, 7, 2}, // EBD minor=2
    {0x05BF50E0U, 23541, 7, 0}, // EBD minor=3
    {0x05BF50E1U, 23541, 7, 1}, // EBD minor=3
    {0x05BF50E2U, 23541, 7, 2}, // EBD minor=3
    {0x05BF60E0U, 23542, 7, 0}, // EBD minor=4
    {0x05BF60E1U, 23542, 7, 1}, // EBD minor=4
    {0x05BF60E2U, 23542, 7, 2}, // EBD minor=4
    {0x05BF70E0U, 23543, 7, 0}, // EBD minor=5
    {0x05BF70E1U, 23543, 7, 1}, // EBD minor=5
    {0x05BF70E2U, 23543, 7, 2}, // EBD minor=5
    {0x05BF80E0U, 23544, 7, 0}, // EBD minor=6
    {0x05BF80E1U, 23544, 7, 1}, // EBD minor=6
    {0x05BF80E2U, 23544, 7, 2}, // EBD minor=6
    {0x05BF90E0U, 23545, 7, 0}, // EBD minor=7
    {0x05BF90E1U, 23545, 7, 1}, // EBD minor=7
    {0x05BF90E2U, 23545, 7, 2}, // EBD minor=7
    {0x05BFA0E0U, 23546, 7, 0}, // EBD minor=8
    {0x05BFA0E1U, 23546, 7, 1}, // EBD minor=8
    {0x05BFA0E2U, 23546, 7, 2}, // EBD minor=8
    {0x05BFB0E0U, 23547, 7, 0}, // EBD minor=9
    {0x05BFB0E1U, 23547, 7, 1}, // EBD minor=9
    {0x05BFB0E2U, 23547, 7, 2}, // EBD minor=9
    {0x05BFC0E0U, 23548, 7, 0}, // EBD minor=10
    {0x05BFC0E1U, 23548, 7, 1}, // EBD minor=10
    {0x05BFC0E2U, 23548, 7, 2}, // EBD minor=10
    {0x05BFD0E0U, 23549, 7, 0}, // EBD minor=11
    {0x05BFD0E1U, 23549, 7, 1}, // EBD minor=11
    {0x05BFD0E2U, 23549, 7, 2}, // EBD minor=11
    {0x05BFE0E0U, 23550, 7, 0}, // EBD minor=12
    {0x05BFE0E2U, 23550, 7, 2}, // EBD minor=12
    {0x05BFE0E3U, 23550, 7, 3}, // EBD minor=12
    {0x05BFF0E0U, 23551, 7, 0}, // EBD minor=13
    {0x05BFF0E1U, 23551, 7, 1}, // EBD minor=13
    {0x05BFF0E2U, 23551, 7, 2}, // EBD minor=13
    {0x05C000E0U, 23552, 7, 0}, // EBD minor=14
    {0x05C000E1U, 23552, 7, 1}, // EBD minor=14
    {0x05C000E2U, 23552, 7, 2}, // EBD minor=14
    {0x05C010E0U, 23553, 7, 0}, // EBD minor=15
    {0x05C010E1U, 23553, 7, 1}, // EBD minor=15
    {0x05C010E2U, 23553, 7, 2}, // EBD minor=15
    {0x05BFE0F2U, 23550, 7, 18}, // LL result[0] SLICE_X42Y185 AQ
    {0x05BFE0F4U, 23550, 7, 20}, // LL result[1] SLICE_X42Y185 BQ
    {0x05BFE0F8U, 23550, 7, 24}, // LL result[2] SLICE_X42Y185 CQ
    {0x05BFE0FAU, 23550, 7, 26}, // LL result[3] SLICE_X42Y185 DQ
    {0x05BFE10AU, 23550, 8, 10}, // LL result[4] SLICE_X42Y185 EQ
    {0x05BFE10CU, 23550, 8, 12}, // LL result[5] SLICE_X42Y185 FQ
    {0x05BFE110U, 23550, 8, 16}, // LL result[6] SLICE_X42Y185 GQ
    {0x05BFE112U, 23550, 8, 18}, // LL result[7] SLICE_X42Y185 HQ
    {0x05BFE122U, 23550, 9, 2}, // LL result[8] SLICE_X42Y186 AQ
    {0x05BFE124U, 23550, 9, 4}, // LL result[9] SLICE_X42Y186 BQ
    {0x05BFE128U, 23550, 9, 8}, // LL result[10] SLICE_X42Y186 CQ
    {0x05BFE12AU, 23550, 9, 10}, // LL result[11] SLICE_X42Y186 DQ
    {0x05BFE13AU, 23550, 9, 26}, // LL result[12] SLICE_X42Y186 EQ
    {0x05BFE13CU, 23550, 9, 28}, // LL result[13] SLICE_X42Y186 FQ
    {0x05BFE140U, 23550, 10, 0}, // LL result[14] SLICE_X42Y186 GQ
    {0x05BFE142U, 23550, 10, 2} // LL result[15] SLICE_X42Y186 HQ
};

#endif // EBD_TABLE_H
