/**
 * @file    rrc_dut.hpp
 * @brief   RRC 匹配滤波器 PS-PL BRAM 传输驱动与通信语义级故障评估器
 *          对齐 bram_ctrl.v 地址映射:
 *          - 0x0040: rrc_mismatch_cnt[15:0]
 *          - 0x0044: {dut_valid_cnt[7:0], gld_valid_cnt[7:0], first_err_idx[15:0]}
 *          - 0x0048: rrc_max_abs_err[31:0]
 *          - 0x004C: rrc_sym_err_cnt[15:0]
 *          - 0x0100: {flush_len[7:0], sample_len[7:0]}
 *          - 0x0104: {num_syms[7:0], sym_step[7:0], sym_offset[7:0]}
 *          - 0x0200..0x03FC: stim_mem[0:127]
 *          - 0x0400..0x05FC: dut_out_mem[0:127]
 *          - 0x0600..0x07FC: gld_out_mem[0:127]
 */

#ifndef ZYNQ_FAULT_TEST_RRC_DUT_HPP
#define ZYNQ_FAULT_TEST_RRC_DUT_HPP

#include <stdint.h>
#include <stddef.h>
#include "hal/isem_hal.h"
#include "drivers/sem-types.hpp"
#include "test/test_types.hpp"

namespace rrc {

static constexpr uint32_t kOffsetMismatchCnt = 0x0040U;
static constexpr uint32_t kOffsetFirstErr    = 0x0044U;
static constexpr uint32_t kOffsetMaxAbsErr   = 0x0048U;
static constexpr uint32_t kOffsetSymErrCnt   = 0x004CU;
static constexpr uint32_t kOffsetLenCfg      = 0x0100U;
static constexpr uint32_t kOffsetSymCfg      = 0x0104U;
static constexpr uint32_t kOffsetExecCycles  = 0x002CU;
static constexpr uint32_t kOffsetStimBase    = 0x0200U;
static constexpr uint32_t kOffsetDutOutBase  = 0x0400U;
static constexpr uint32_t kOffsetGldOutBase  = 0x0600U;

struct RrcRunSummary {
    uint16_t mismatchCnt{0};
    uint16_t firstErrIdx{0xFFFFU};
    uint8_t  dutValidCnt{0};
    uint8_t  gldValidCnt{0};
    uint32_t maxAbsErr{0};
    uint16_t symErrCnt{0};

    void readFromHardware(ISemHal& hal) {
        mismatchCnt   = static_cast<uint16_t>(hal.read32(kOffsetMismatchCnt) & 0xFFFFU);
        uint32_t info = hal.read32(kOffsetFirstErr);
        firstErrIdx   = static_cast<uint16_t>(info & 0xFFFFU);
        gldValidCnt   = static_cast<uint8_t>((info >> 16) & 0xFFU);
        dutValidCnt   = static_cast<uint8_t>((info >> 24) & 0xFFU);
        maxAbsErr     = hal.read32(kOffsetMaxAbsErr);
        symErrCnt     = static_cast<uint16_t>(hal.read32(kOffsetSymErrCnt) & 0xFFFFU);
    }
};

inline bool uploadConfigAndStimulus(ISemHal& hal,
                                    uint8_t sampleLen,
                                    uint8_t flushLen,
                                    uint8_t symOffset,
                                    uint8_t symStep,
                                    uint8_t numSyms,
                                    uint32_t execCycles,
                                    const int16_t* stimSamples) {
    if (stimSamples == nullptr || sampleLen == 0 || sampleLen > 128U) {
        return false;
    }
    const uint32_t lenCfg = (static_cast<uint32_t>(flushLen) << 8) | sampleLen;
    const uint32_t symCfg = (static_cast<uint32_t>(numSyms) << 16) |
                            (static_cast<uint32_t>(symStep) << 8) |
                            symOffset;
    hal.write32(kOffsetLenCfg, lenCfg);
    hal.write32(kOffsetSymCfg, symCfg);
    hal.write32(kOffsetExecCycles, execCycles);

    for (uint32_t k = 0; k < sampleLen; ++k) {
        hal.write32(kOffsetStimBase + (k << 2), static_cast<uint32_t>(static_cast<int32_t>(stimSamples[k])));
    }

    // BRAM 写回读完整性校验，防总线或地址线异常
    if (hal.read32(kOffsetLenCfg) != lenCfg || hal.read32(kOffsetSymCfg) != symCfg) {
        return false;
    }
    for (uint32_t k = 0; k < sampleLen; ++k) {
        int32_t rd = static_cast<int32_t>(hal.read32(kOffsetStimBase + (k << 2)));
        if (rd != static_cast<int32_t>(stimSamples[k])) {
            return false;
        }
    }
    return true;
}

inline void writeStimulusFast(ISemHal& hal, uint8_t sampleLen, const int16_t* stimSamples) {
    for (uint32_t k = 0; k < sampleLen; ++k) {
        hal.write32(kOffsetStimBase + (k << 2), static_cast<uint32_t>(static_cast<int32_t>(stimSamples[k])));
    }
}

inline void readOutputWaveform(ISemHal& hal, uint32_t baseOffset, int32_t* outBuf, size_t count) {
    for (size_t k = 0; k < count; ++k) {
        outBuf[k] = static_cast<int32_t>(hal.read32(baseOffset + (static_cast<uint32_t>(k) << 2)));
    }
}

inline FaultEffect evaluateRrc(const PlTxnResult& txn,
                               const RrcRunSummary& sum,
                               uint8_t expectedValidCnt,
                               uint32_t tolMaxAbsErr) {
    if (!txn.ok || txn.timedOut ||
        sum.dutValidCnt != expectedValidCnt ||
        sum.gldValidCnt != expectedValidCnt) {
        return FaultEffect::SystemFailure;
    }
    if (sum.mismatchCnt == 0U && !txn.dutMismatch) {
        return FaultEffect::Silent;
    }
    if (sum.symErrCnt == 0U && sum.maxAbsErr <= tolMaxAbsErr) {
        return FaultEffect::Tolerable;
    }
    return FaultEffect::Intolerable;
}

} // namespace rrc

#endif // ZYNQ_FAULT_TEST_RRC_DUT_HPP
