/**
 * @file    ebd_table.h
 * @brief   Authentic PBlock Essential Bits & LL Target Table for Adder DUT (fault-9eg)
 */

#ifndef EBD_TABLE_H
#define EBD_TABLE_H

#include <stdint.h>

struct PBlockTarget {
    uint32_t far;
    uint16_t frame;
    uint8_t  word;
    uint8_t  bit;
};

constexpr uint32_t ALL_TARGET_COUNT = 64;
static const PBlockTarget ALL_TARGETS[ALL_TARGET_COUNT] = {
    {0x04342690U, 17218, 52, 16}, // EBD minor=0
    {0x04342691U, 17218, 52, 17}, // EBD minor=0
    {0x04342692U, 17218, 52, 18}, // EBD minor=0
    {0x04343690U, 17219, 52, 16}, // EBD minor=1
    {0x04343691U, 17219, 52, 17}, // EBD minor=1
    {0x04343692U, 17219, 52, 18}, // EBD minor=1
    {0x04344690U, 17220, 52, 16}, // EBD minor=2
    {0x04344691U, 17220, 52, 17}, // EBD minor=2
    {0x04344692U, 17220, 52, 18}, // EBD minor=2
    {0x04345690U, 17221, 52, 16}, // EBD minor=3
    {0x04345691U, 17221, 52, 17}, // EBD minor=3
    {0x04345692U, 17221, 52, 18}, // EBD minor=3
    {0x04346690U, 17222, 52, 16}, // EBD minor=4
    {0x04346691U, 17222, 52, 17}, // EBD minor=4
    {0x04346692U, 17222, 52, 18}, // EBD minor=4
    {0x04347690U, 17223, 52, 16}, // EBD minor=5
    {0x04347691U, 17223, 52, 17}, // EBD minor=5
    {0x04347692U, 17223, 52, 18}, // EBD minor=5
    {0x04348690U, 17224, 52, 16}, // EBD minor=6
    {0x04348691U, 17224, 52, 17}, // EBD minor=6
    {0x04348692U, 17224, 52, 18}, // EBD minor=6
    {0x04349690U, 17225, 52, 16}, // EBD minor=7
    {0x04349691U, 17225, 52, 17}, // EBD minor=7
    {0x04349692U, 17225, 52, 18}, // EBD minor=7
    {0x0434A690U, 17226, 52, 16}, // EBD minor=8
    {0x0434A691U, 17226, 52, 17}, // EBD minor=8
    {0x0434A692U, 17226, 52, 18}, // EBD minor=8
    {0x0434B690U, 17227, 52, 16}, // EBD minor=9
    {0x0434B691U, 17227, 52, 17}, // EBD minor=9
    {0x0434B692U, 17227, 52, 18}, // EBD minor=9
    {0x0434C690U, 17228, 52, 16}, // EBD minor=10
    {0x0434C691U, 17228, 52, 17}, // EBD minor=10
    {0x0434C692U, 17228, 52, 18}, // EBD minor=10
    {0x0434D690U, 17229, 52, 16}, // EBD minor=11
    {0x0434D691U, 17229, 52, 17}, // EBD minor=11
    {0x0434D692U, 17229, 52, 18}, // EBD minor=11
    {0x0434E680U, 17230, 52, 0}, // EBD minor=12
    {0x0434E682U, 17230, 52, 2}, // EBD minor=12
    {0x0434E683U, 17230, 52, 3}, // EBD minor=12
    {0x0434F680U, 17231, 52, 0}, // EBD minor=13
    {0x0434F681U, 17231, 52, 1}, // EBD minor=13
    {0x0434F682U, 17231, 52, 2}, // EBD minor=13
    {0x04350680U, 17232, 52, 0}, // EBD minor=14
    {0x04350681U, 17232, 52, 1}, // EBD minor=14
    {0x04350682U, 17232, 52, 2}, // EBD minor=14
    {0x04351680U, 17233, 52, 0}, // EBD minor=15
    {0x04351681U, 17233, 52, 1}, // EBD minor=15
    {0x04351682U, 17233, 52, 2}, // EBD minor=15
    {0x0434E692U, 17230, 52, 18}, // LL result[0] SLICE_X50Y153 AQ
    {0x0434E694U, 17230, 52, 20}, // LL result[1] SLICE_X50Y153 BQ
    {0x0434E698U, 17230, 52, 24}, // LL result[2] SLICE_X50Y153 CQ
    {0x0434E69AU, 17230, 52, 26}, // LL result[3] SLICE_X50Y153 DQ
    {0x0434E6AAU, 17230, 53, 10}, // LL result[4] SLICE_X50Y153 EQ
    {0x0434E6ACU, 17230, 53, 12}, // LL result[5] SLICE_X50Y153 FQ
    {0x0434E6B0U, 17230, 53, 16}, // LL result[6] SLICE_X50Y153 GQ
    {0x0434E6B2U, 17230, 53, 18}, // LL result[7] SLICE_X50Y153 HQ
    {0x0434E6C2U, 17230, 54, 2}, // LL result[8] SLICE_X50Y154 AQ
    {0x0434E6C4U, 17230, 54, 4}, // LL result[9] SLICE_X50Y154 BQ
    {0x0434E6C8U, 17230, 54, 8}, // LL result[10] SLICE_X50Y154 CQ
    {0x0434E6CAU, 17230, 54, 10}, // LL result[11] SLICE_X50Y154 DQ
    {0x0434E6DAU, 17230, 54, 26}, // LL result[12] SLICE_X50Y154 EQ
    {0x0434E6DCU, 17230, 54, 28}, // LL result[13] SLICE_X50Y154 FQ
    {0x0434E6E0U, 17230, 55, 0}, // LL result[14] SLICE_X50Y154 GQ
    {0x0434E6E2U, 17230, 55, 2} // LL result[15] SLICE_X50Y154 HQ
};

#endif // EBD_TABLE_H
