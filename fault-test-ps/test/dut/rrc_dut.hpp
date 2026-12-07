/**
 * @file    rrc_dut.hpp
 * @brief   33-tap I/Q DSP48E2 匹配滤波器 PS-PL BRAM 驱动、SNR 计算与故障分级评估器
 *          对齐 bram_ctrl.v 地址映射:
 *          - 0x0040: rrc_mismatch_cnt[15:0]
 *          - 0x0044: {dut_valid_cnt[7:0], gld_valid_cnt[7:0], first_err_idx[15:0]}
 *          - 0x0048: rrc_max_abs_err[31:0]
 *          - 0x004C: rrc_sym_err_cnt[15:0]
 *          - 0x0100: {flush_len[7:0], sample_len[7:0]}
 *          - 0x0104: {num_syms[7:0], sym_step[7:0], sym_offset[7:0]}
 *          - 0x0200..0x03FC: stim_mem[0:127]      ({I_Q14[15:0], Q_Q14[15:0]})
 *          - 0x0400..0x05FC: dut_out_i_mem[0:127] (sfix32_En28 DUT I 路输出)
 *          - 0x0600..0x07FC: gld_out_i_mem[0:127] (sfix32_En28 Golden I 路输出)
 *          - 0x0800..0x09FC: dut_out_q_mem[0:127] (sfix32_En28 DUT Q 路输出)
 *          - 0x0A00..0x0BFC: gld_out_q_mem[0:127] (sfix32_En28 Golden Q 路输出)
 */

#ifndef ZYNQ_FAULT_TEST_RRC_DUT_HPP
#define ZYNQ_FAULT_TEST_RRC_DUT_HPP

#include <stdint.h>
#include <stddef.h>
#include <math.h>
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
static constexpr uint32_t kOffsetDutOutIBase = 0x0400U;
static constexpr uint32_t kOffsetGldOutIBase = 0x0600U;
static constexpr uint32_t kOffsetDutOutQBase = 0x0800U;
static constexpr uint32_t kOffsetGldOutQBase = 0x0A00U;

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

struct SnrMetrics {
    double snrVsGoldenDb{999.0}; // 10*log10(sum|y_gld|^2 / sum|y_dut - y_gld|^2), 999.0 表示零误差(无穷大)
    double snrVsCleanDb{999.0};  // 10*log10(sum|y_clean|^2 / sum|y_dut - y_clean|^2)
};

inline bool uploadConfigAndStimulus(ISemHal& hal,
                                    uint8_t sampleLen,
                                    uint8_t flushLen,
                                    uint8_t symOffset,
                                    uint8_t symStep,
                                    uint8_t numSyms,
                                    uint32_t execCycles,
                                    const uint32_t* stimIqWords) {
    if (stimIqWords == nullptr || sampleLen == 0 || sampleLen > 128U) {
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
        hal.write32(kOffsetStimBase + (k << 2), stimIqWords[k]);
    }

    if (hal.read32(kOffsetLenCfg) != lenCfg || hal.read32(kOffsetSymCfg) != symCfg) {
        return false;
    }
    for (uint32_t k = 0; k < sampleLen; ++k) {
        if (hal.read32(kOffsetStimBase + (k << 2)) != stimIqWords[k]) {
            return false;
        }
    }
    return true;
}

inline void writeStimulusFast(ISemHal& hal, uint8_t sampleLen, const uint32_t* stimIqWords) {
    for (uint32_t k = 0; k < sampleLen; ++k) {
        hal.write32(kOffsetStimBase + (k << 2), stimIqWords[k]);
    }
}

inline void readOutputWaveform(ISemHal& hal, uint32_t baseOffset, int32_t* outBuf, size_t count) {
    for (size_t k = 0; k < count; ++k) {
        outBuf[k] = static_cast<int32_t>(hal.read32(baseOffset + (static_cast<uint32_t>(k) << 2)));
    }
}

inline double computeComplexSnrDb(const int32_t* dutI,
                                  const int32_t* dutQ,
                                  const int32_t* refI,
                                  const int32_t* refQ,
                                  size_t count) {
    double sigPow = 0.0;
    double errPow = 0.0;
    for (size_t k = 0; k < count; ++k) {
        const double ri = static_cast<double>(refI[k]);
        const double rq = static_cast<double>(refQ[k]);
        const double ei = static_cast<double>(dutI[k]) - ri;
        const double eq = static_cast<double>(dutQ[k]) - rq;
        sigPow += ri * ri + rq * rq;
        errPow += ei * ei + eq * eq;
    }
    if (errPow <= 0.0) {
        return 999.0;
    }
    if (sigPow <= 0.0) {
        return -999.0;
    }
    return 10.0 * log10(sigPow / errPow);
}

inline SnrMetrics readAndComputeSnr(ISemHal& hal,
                                    size_t count,
                                    const int32_t* cleanRefI,
                                    const int32_t* cleanRefQ,
                                    int32_t* dutIBuf,
                                    int32_t* dutQBuf,
                                    int32_t* gldIBuf,
                                    int32_t* gldQBuf) {
    readOutputWaveform(hal, kOffsetDutOutIBase, dutIBuf, count);
    readOutputWaveform(hal, kOffsetDutOutQBase, dutQBuf, count);
    readOutputWaveform(hal, kOffsetGldOutIBase, gldIBuf, count);
    readOutputWaveform(hal, kOffsetGldOutQBase, gldQBuf, count);

    SnrMetrics m;
    m.snrVsGoldenDb = computeComplexSnrDb(dutIBuf, dutQBuf, gldIBuf, gldQBuf, count);
    if (cleanRefI != nullptr && cleanRefQ != nullptr) {
        m.snrVsCleanDb = computeComplexSnrDb(dutIBuf, dutQBuf, cleanRefI, cleanRefQ, count);
    } else {
        m.snrVsCleanDb = m.snrVsGoldenDb;
    }
    return m;
}

inline FaultEffect evaluateRrc(const PlTxnResult& txn,
                               const RrcRunSummary& sum,
                               uint8_t expectedValidCnt,
                               uint32_t tolMaxAbsErr,
                               double snrVsGoldenDb,
                               double minTolSnrDb) {
    if (!txn.ok || txn.timedOut ||
        sum.dutValidCnt != expectedValidCnt ||
        sum.gldValidCnt != expectedValidCnt) {
        return FaultEffect::SystemFailure;
    }
    if (sum.mismatchCnt == 0U && !txn.dutMismatch) {
        return FaultEffect::Silent;
    }
    if (sum.symErrCnt == 0U && sum.maxAbsErr <= tolMaxAbsErr && snrVsGoldenDb >= minTolSnrDb) {
        return FaultEffect::Tolerable;
    }
    return FaultEffect::Intolerable;
}

} // namespace rrc

#endif // ZYNQ_FAULT_TEST_RRC_DUT_HPP
