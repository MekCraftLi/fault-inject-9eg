/**
 * @file    ebd_table.h
 * @brief   Authentic PBlock Essential Bits Target Table for Adder DUT (fault-9eg)
 *          Extracted from top.ebd (Slice X42Y133..136, Tiles CLEL_R_X28Y133..136)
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

constexpr uint32_t ALL_TARGET_COUNT = 36;
static const PBlockTarget ALL_TARGETS[ALL_TARGET_COUNT] = {
    {0x04101349U, 16641, 26, 9},
    {0x04102349U, 16642, 26, 9},
    {0x04103349U, 16643, 26, 9},
    {0x04104349U, 16644, 26, 9},
    {0x04105347U, 16645, 26, 7},
    {0x04105349U, 16645, 26, 9},
    {0x0410535FU, 16645, 26, 31},
    {0x04106347U, 16646, 26, 7},
    {0x04106349U, 16646, 26, 9},
    {0x0410635FU, 16646, 26, 31},
    {0x04107347U, 16647, 26, 7},
    {0x04107349U, 16647, 26, 9},
    {0x0410735FU, 16647, 26, 31},
    {0x04108347U, 16648, 26, 7},
    {0x04108349U, 16648, 26, 9},
    {0x0410835FU, 16648, 26, 31},
    {0x04109348U, 16649, 26, 8},
    {0x0410934AU, 16649, 26, 10},
    {0x0410A348U, 16650, 26, 8},
    {0x0410C347U, 16652, 26, 7},
    {0x04112278U, 16658, 19, 24},
    {0x04113278U, 16659, 19, 24},
    {0x04114278U, 16660, 19, 24},
    {0x04115278U, 16661, 19, 24},
    {0x0411A278U, 16666, 19, 24},
    {0x0411A279U, 16666, 19, 25},
    {0x0411B278U, 16667, 19, 24},
    {0x0411B279U, 16667, 19, 25},
    {0x0411C278U, 16668, 19, 24},
    {0x0411C279U, 16668, 19, 25},
    {0x0411D278U, 16669, 19, 24},
    {0x0411D279U, 16669, 19, 25},
    {0x04122279U, 16674, 19, 25},
    {0x04123279U, 16675, 19, 25},
    {0x04124279U, 16676, 19, 25},
    {0x04125279U, 16677, 19, 25}
};

#endif // EBD_TABLE_H
