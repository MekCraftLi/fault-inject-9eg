/**
 * @file    main.cpp
 * @brief   ZYNQ UltraScale+ (XCZU9EG) RRC 匹配滤波器闭环语义故障注入与主动合理性分析平台
 */

#include <stdint.h>
#include <string.h>
#include "xil_io.h"
#include "xil_printf.h"
#include "xparameters.h"

#include "hal/zynqsem_hal.hpp"
#include "drivers/sem-device.hpp"
#include "utils/time.hpp"
#include "test/test_types.hpp"
#include "test/dut/rrc_dut.hpp"
#include "application/rrc_vectors.h"
#include "application/ebd_table.h"

#ifndef XPAR_BRAM_0_BASEADDR
#define XPAR_BRAM_0_BASEADDR 0x80000000U
#endif

static constexpr uint32_t MAX_SHARED_LOG_ENTRIES = 262144U;

struct SharedTestLog {
    uint32_t magic;
    uint32_t status;
    uint32_t totalCount;
    uint32_t completedCount;
    uint32_t silentCount;
    uint32_t tolerableCount;
    uint32_t intolerableCount;
    uint32_t systemFailureCount;
    uint32_t recoveryFailureCount;
    uint32_t postRecovCorruptCount;
    uint64_t totalDurationUs;
    struct Entry {
        uint32_t far;
        uint32_t maxAbsErr;
        uint16_t mismatchCnt;
        uint16_t symErrCnt;
        uint8_t  dutValidCnt;
        uint8_t  minor;
        uint8_t  effect;
        uint8_t  recovered;
        uint32_t durationUs;
    } entries[MAX_SHARED_LOG_ENTRIES];
};

static constexpr uintptr_t SHARED_LOG_ADDR = 0x20000000U;

struct MinorStats {
    uint32_t total{0};
    uint32_t silent{0};
    uint32_t tolerable{0};
    uint32_t intolerable{0};
    uint32_t sysFail{0};
    uint32_t symErrHits{0};
};

static const char* effectToStr(FaultEffect eff) {
    switch (eff) {
        case FaultEffect::Silent:        return "Silent";
        case FaultEffect::Tolerable:     return "Tolerable";
        case FaultEffect::Intolerable:   return "Intolerable";
        case FaultEffect::SystemFailure: return "SysFail";
        default:                         return "Unknown";
    }
}

static bool verifyWaveformAgainstMatlab(ISemHal& hal,
                                        SemDevice& sem,
                                        uint32_t setIdx,
                                        const int16_t* stim,
                                        const int32_t* goldenVec) {
    if (!rrc::uploadConfigAndStimulus(hal,
                                      static_cast<uint8_t>(RRC_SAMPLE_LEN),
                                      static_cast<uint8_t>(RRC_FLUSH_LEN),
                                      static_cast<uint8_t>(RRC_SYM_OFFSET),
                                      static_cast<uint8_t>(RRC_SYM_STEP),
                                      static_cast<uint8_t>(RRC_NUM_SYMS),
                                      RRC_EXEC_CYCLES,
                                      stim)) {
        xil_printf("[Baseline][ERR] BRAM stim write/readback verify failed (Set %u)!\r\n", setIdx);
        return false;
    }

    PlTxnResult res = sem.runBaselineOnly(RRC_EXEC_CYCLES, 2000);
    rrc::RrcRunSummary sum;
    sum.readFromHardware(hal);

    if (!res.ok || res.timedOut || res.dutMismatch || sum.mismatchCnt != 0U ||
        sum.dutValidCnt != RRC_VALID_LEN || sum.gldValidCnt != RRC_VALID_LEN) {
        xil_printf("[Baseline][ERR] Set %u PL baseline run error! ok=%d to=%d mis=%d dutMis=%u dutV=%u gldV=%u\r\n",
                   setIdx, res.ok ? 1 : 0, res.timedOut ? 1 : 0, res.dutMismatch ? 1 : 0,
                   sum.mismatchCnt, sum.dutValidCnt, sum.gldValidCnt);
        return false;
    }

    int32_t dutWave[128]{};
    int32_t gldWave[128]{};
    rrc::readOutputWaveform(hal, rrc::kOffsetDutOutBase, dutWave, RRC_VALID_LEN);
    rrc::readOutputWaveform(hal, rrc::kOffsetGldOutBase, gldWave, RRC_VALID_LEN);

    uint32_t mlMismatch = 0U;
    uint32_t symErr     = 0U;
    for (uint32_t k = 0U; k < RRC_VALID_LEN; ++k) {
        if (dutWave[k] != goldenVec[k] || gldWave[k] != goldenVec[k]) {
            if (mlMismatch < 5U) {
                xil_printf("  [MatlabDiff k=%u] dut=%d gld=%d matlab=%d\r\n",
                           k, dutWave[k], gldWave[k], goldenVec[k]);
            }
            mlMismatch++;
        }
    }
    for (uint32_t s = 0U; s < RRC_NUM_SYMS; ++s) {
        uint32_t idx = RRC_SYM_OFFSET + s * RRC_SYM_STEP;
        int8_t dec = (dutWave[idx] >= 0) ? 1 : -1;
        if (dec != RRC_TX_SYMS[s]) {
            symErr++;
        }
    }

    xil_printf("[Baseline Set %u] valid=%u/%u mlDiff=%u symErr=%u/%u spot[24]=%d spot[28]=%d spot[32]=%d (dt=%uus)\r\n",
               setIdx, sum.dutValidCnt, sum.gldValidCnt, mlMismatch, symErr, RRC_NUM_SYMS,
               dutWave[24], dutWave[28], dutWave[32], res.durationUs);
    return (mlMismatch == 0U && symErr == 0U);
}

int main() {
    // 1. 释放 PS CSU PCAP 锁定，交由 PL SEM ICAPE3 控制配置读写
    constexpr uintptr_t CSU_PCAP_CTRL_REG = 0xFFCA3008U;
    uint32_t pcapBefore = Xil_In32(CSU_PCAP_CTRL_REG);
    Xil_Out32(CSU_PCAP_CTRL_REG, pcapBefore & ~0x1U);
    uint32_t pcapAfter = Xil_In32(CSU_PCAP_CTRL_REG);

    xil_printf("\r\n============================================================\r\n");
    xil_printf("  XCZU9EG RRC Matched Filter Closed-Loop Fault Injection (v5.0)\r\n");
    xil_printf("  DUT: 25-tap CSD RRC (Q1.15->Q2.29, span=6, sps=4, beta=0.35)\r\n");
    xil_printf("  Targets: %u bits (DCP+LL+EBD full CLEL_R isolation)\r\n", ALL_TARGET_COUNT);
    xil_printf("  CSU_PCAP_CTRL: 0x%08X -> 0x%08X\r\n", pcapBefore, pcapAfter);
    xil_printf("============================================================\r\n");

    ZynqSemHal hal(XPAR_BRAM_0_BASEADDR);
    SemDevice sem(hal);

    // 2. 等待 PL SEM + fault_inj_fsm 就绪
    xil_printf("[Init] Waiting for SEM Ultra+ and PL FSM ready...\r\n");
    if (!sem.waitForInitReady(5000)) {
        xil_printf("[Init][WARN] Init wait timeout! rawStatus=0x%08X fsm=0x%02X\r\n",
                   sem.readRawStatus(), static_cast<unsigned>(sem.getFsmState()));
        if (!sem.softReset(2000)) {
            xil_printf("[Init][ERR] PL FSM failed! ABORT.\r\n");
            xil_printf("[DONE] ALL TESTS COMPLETED (ABORTED)\r\n");
            return -1;
        }
    }
    xil_printf("[Init] Ready! SEM=%s rawStatus=0x%08X fsmState=%u\r\n",
               toString(sem.getSemState()), sem.readRawStatus(), static_cast<unsigned>(sem.getFsmState()));

    // 3. PS-PL 波形传输及与 MATLAB R2026a 黄金向量 1:1 对拍验证 (Set 0 & Set 1)
    if (!verifyWaveformAgainstMatlab(hal, sem, 0U, RRC_STIM_SET0, RRC_GOLDEN_Q29_SET0) ||
        !verifyWaveformAgainstMatlab(hal, sem, 1U, RRC_STIM_SET1, RRC_GOLDEN_Q29_SET1)) {
        xil_printf("[Init][ERR] MATLAB golden waveform mismatch! ABORT.\r\n");
        xil_printf("[DONE] ALL TESTS COMPLETED (BASELINE FAILED)\r\n");
        return -1;
    }

    // Q 命令抽样自检
    for (uint32_t p = 0U; p < 2U; ++p) {
        uint32_t probeIdx = (p == 0U) ? 0U : (ALL_TARGET_COUNT / 2U);
        PlTxnResult qRes = sem.queryFrame(ALL_TARGETS[probeIdx].far, 1000);
        xil_printf("[Query %u] LFA=0x%08X ok=%d err=%s preWord=0x%08X preBit=%u dt=%uus\r\n",
                   p, ALL_TARGETS[probeIdx].far, qRes.ok ? 1 : 0, toString(qRes.errCode),
                   qRes.preWord, qRes.preBit, qRes.durationUs);
    }

    // 4. 初始化 DDR4 遥测日志区
    volatile SharedTestLog* log = reinterpret_cast<volatile SharedTestLog*>(SHARED_LOG_ADDR);
    log->magic                  = 0x52524331U; // "RRC1"
    log->status                 = 1U;
    log->totalCount             = ALL_TARGET_COUNT;
    log->completedCount         = 0U;
    log->silentCount            = 0U;
    log->tolerableCount         = 0U;
    log->intolerableCount       = 0U;
    log->systemFailureCount     = 0U;
    log->recoveryFailureCount   = 0U;
    log->postRecovCorruptCount  = 0U;
    log->totalDurationUs        = 0ULL;

    TestSummary summary{};
    uint64_t totalDur64 = 0ULL;
    MinorStats minorStats[16]{};
    uint32_t totalSymErrHits = 0U;

    // 连续相同异常指纹监控（主动识别潜在不可恢复锁死）
    uint32_t lastAnomMaxErr  = 0U;
    uint16_t lastAnomMisCnt  = 0U;
    uint32_t sameAnomRunLen  = 0U;
    uint32_t maxSameAnomRun  = 0U;
    bool     stuckWarned     = false;

    xil_printf("\r\n----------------------------------------------------------------------------------------------------------------------------------\r\n");
    xil_printf("| Idx     | Frm   | W:B   | Mn | LFA        | Flip | PreWord->PostWord | FC | Mis/Vld | MaxAbsErr  | SymE | Effect      | Rcv  | us   |\r\n");
    xil_printf("|---------+-------+-------+----+------------+------+-------------------+----+---------+------------+------+-------------+------+------|\r\n");

    // 5. 全量闭环注错与恢复主循环
    for (uint32_t i = 0U; i < ALL_TARGET_COUNT; ++i) {
        const PBlockTarget& tgt = ALL_TARGETS[i];
        const int16_t* stim = ((i & 1U) == 0U) ? RRC_STIM_SET0 : RRC_STIM_SET1;
        rrc::writeStimulusFast(hal, static_cast<uint8_t>(RRC_SAMPLE_LEN), stim);

        PlTxnResult inj = sem.injectAndRun(tgt.far, 0U, 0U, RRC_EXEC_CYCLES, 2000);
        rrc::RrcRunSummary rsum;
        rsum.readFromHardware(hal);

        FaultEffect eff = rrc::evaluateRrc(inj, rsum, static_cast<uint8_t>(RRC_VALID_LEN), RRC_TOL_MAX_ERR);
        if (rsum.symErrCnt > 0U) {
            totalSymErrHits++;
        }

        // 单比特恢复
        bool recovered = true;
        if (inj.errCode != PlErrCode::NoFlip && inj.errCode != PlErrCode::PsTimeout && !inj.timedOut) {
            PlTxnResult rec = sem.recoverBit(tgt.far, 2000);
            recovered = rec.ok;
            if (!recovered) {
                xil_printf("[WARN] Recover failed idx=%u LFA=0x%08X err=%s failCnt=%u pre=%u post=%u\r\n",
                           i + 1U, tgt.far, toString(rec.errCode), rec.failCount, rec.preBit, rec.postBit);
            }
        }

        // 恢复后主动基线完整性检查：非静默故障恢复后及每 500 点复核一次无注错基线
        if (eff != FaultEffect::Silent || ((i + 1U) % 500U) == 0U) {
            PlTxnResult base = sem.runBaselineOnly(RRC_EXEC_CYCLES, 2000);
            rrc::RrcRunSummary bsum;
            bsum.readFromHardware(hal);
            if (!base.ok || base.timedOut || base.dutMismatch ||
                bsum.mismatchCnt != 0U || bsum.dutValidCnt != RRC_VALID_LEN) {
                log->postRecovCorruptCount++;
                xil_printf("[CRITICAL][PostRecovCorrupt] idx=%u Frm=%u W:B=%u:%u Mn=%u mis=%u vld=%u/%u maxErr=0x%08X\r\n",
                           i + 1U, tgt.frame, tgt.word, tgt.bit, tgt.minor,
                           bsum.mismatchCnt, bsum.dutValidCnt, bsum.gldValidCnt, bsum.maxAbsErr);
                if (log->postRecovCorruptCount <= 3U) {
                    int32_t dw[128]{}, gw[128]{};
                    rrc::readOutputWaveform(hal, rrc::kOffsetDutOutBase, dw, RRC_VALID_LEN);
                    rrc::readOutputWaveform(hal, rrc::kOffsetGldOutBase, gw, RRC_VALID_LEN);
                    xil_printf("  FirstCorrupt[errIdx=%u]: dut=%d gld=%d spot[24]=%d/%d\r\n",
                               bsum.firstErrIdx,
                               (bsum.firstErrIdx < RRC_VALID_LEN) ? dw[bsum.firstErrIdx] : 0,
                               (bsum.firstErrIdx < RRC_VALID_LEN) ? gw[bsum.firstErrIdx] : 0,
                               dw[24], gw[24]);
                }
            }
        }

        // 连续异常指纹统计
        if (eff == FaultEffect::Intolerable || eff == FaultEffect::Tolerable) {
            if (rsum.maxAbsErr == lastAnomMaxErr && rsum.mismatchCnt == lastAnomMisCnt) {
                sameAnomRunLen++;
            } else {
                lastAnomMaxErr = rsum.maxAbsErr;
                lastAnomMisCnt = rsum.mismatchCnt;
                sameAnomRunLen = 1U;
            }
            if (sameAnomRunLen > maxSameAnomRun) {
                maxSameAnomRun = sameAnomRunLen;
            }
            if (sameAnomRunLen > 20U && !stuckWarned) {
                stuckWarned = true;
                xil_printf("[WARN][AnomalyGuard] Identical non-zero signature repeated >20x near idx=%u!\r\n", i + 1U);
            }
        } else {
            sameAnomRunLen = 0U;
        }

        uint32_t totalUs = inj.durationUs;
        summary.record(eff, totalUs, recovered);
        totalDur64 += totalUs;

        const uint8_t mn = (tgt.minor < 16U) ? tgt.minor : 15U;
        minorStats[mn].total++;
        if (rsum.symErrCnt > 0U) minorStats[mn].symErrHits++;

        log->completedCount = i + 1U;
        if (i < MAX_SHARED_LOG_ENTRIES) {
            log->entries[i].far         = tgt.far;
            log->entries[i].maxAbsErr   = rsum.maxAbsErr;
            log->entries[i].mismatchCnt = rsum.mismatchCnt;
            log->entries[i].symErrCnt   = rsum.symErrCnt;
            log->entries[i].dutValidCnt = rsum.dutValidCnt;
            log->entries[i].minor       = tgt.minor;
            log->entries[i].effect      = static_cast<uint8_t>(eff);
            log->entries[i].recovered   = recovered ? 1U : 0U;
            log->entries[i].durationUs  = totalUs;
        }

        switch (eff) {
            case FaultEffect::Silent:        log->silentCount++; minorStats[mn].silent++; break;
            case FaultEffect::Tolerable:     log->tolerableCount++; minorStats[mn].tolerable++; break;
            case FaultEffect::Intolerable:   log->intolerableCount++; minorStats[mn].intolerable++; break;
            case FaultEffect::SystemFailure: log->systemFailureCount++; minorStats[mn].sysFail++; break;
        }
        if (!recovered) {
            log->recoveryFailureCount++;
        }

        if (!inj.ok || !recovered || eff != FaultEffect::Silent) {
            xil_printf("| %5u/%-5u | %5u | %2u:%-2u | %2u | 0x%08X | %u->%u | %08X->%08X | %2u | %3u/%-3u | 0x%08X | %4u | %-11s | %-4s | %4u |\r\n",
                       i + 1U, ALL_TARGET_COUNT,
                       static_cast<unsigned>(tgt.frame),
                       static_cast<unsigned>(tgt.word),
                       static_cast<unsigned>(tgt.bit),
                       static_cast<unsigned>(tgt.minor),
                       tgt.far,
                       inj.preBit, inj.postBit,
                       inj.preWord, inj.postWord,
                       inj.failCount,
                       rsum.mismatchCnt, rsum.dutValidCnt,
                       rsum.maxAbsErr,
                       rsum.symErrCnt,
                       (!inj.ok) ? toString(inj.errCode) : effectToStr(eff),
                       recovered ? "PASS" : "FAIL",
                       totalUs);
        } else if (((i + 1U) % 500U) == 0U || (i + 1U) == ALL_TARGET_COUNT) {
            xil_printf("[Progress] %5u/%u Silent=%u Tolerable=%u Intolerable=%u SysFail=%u RecovFail=%u PostCorrupt=%u\r\n",
                       i + 1U, ALL_TARGET_COUNT,
                       summary.silentInjections,
                       summary.tolerableInjections,
                       summary.intolerableInjections,
                       summary.systemFailureInjections,
                       summary.recoveryFailures,
                       log->postRecovCorruptCount);
        }
    }

    log->totalDurationUs = totalDur64;

    xil_printf("----------------------------------------------------------------------------------------------------------------------------------\r\n");
    xil_printf("[Summary] Total=%u Silent=%u Tolerable=%u Intolerable=%u SysFail=%u RecovFail=%u PostCorrupt=%u SymErrPts=%u TotalMs=%u\r\n",
               summary.totalInjections,
               summary.silentInjections,
               summary.tolerableInjections,
               summary.intolerableInjections,
               summary.systemFailureInjections,
               summary.recoveryFailures,
               log->postRecovCorruptCount,
               totalSymErrHits,
               static_cast<uint32_t>(totalDur64 / 1000ULL));

    // 6. 结束基线复核 + 架构层敏感度分析与合理性诊断
    bool finalBaseOk = verifyWaveformAgainstMatlab(hal, sem, 0U, RRC_STIM_SET0, RRC_GOLDEN_Q29_SET0);
    xil_printf("\r\n[Analysis] Per-Minor CRAM Vulnerability Breakdown:\r\n");
    for (uint32_t m = 0U; m < 16U; ++m) {
        if (minorStats[m].total == 0U) continue;
        uint32_t nonSilent = minorStats[m].tolerable + minorStats[m].intolerable + minorStats[m].sysFail;
        uint32_t avfX100 = (nonSilent * 10000U) / minorStats[m].total; // xx.xx%
        xil_printf("  minor=%2u | total=%4u | silent=%4u | tol=%3u | intol=%4u | symErrPts=%4u | AVF=%u.%02u%%\r\n",
                   m, minorStats[m].total, minorStats[m].silent, minorStats[m].tolerable,
                   minorStats[m].intolerable, minorStats[m].symErrHits, avfX100 / 100U, avfX100 % 100U);
    }

    xil_printf("[SanityCheck] finalBaseline=%s postRecovCorrupt=%u maxIdenticalAnomRun=%u => %s\r\n",
               finalBaseOk ? "PASS" : "FAIL",
               log->postRecovCorruptCount,
               maxSameAnomRun,
               (finalBaseOk && log->postRecovCorruptCount == 0U && summary.recoveryFailures == 0U &&
                summary.systemFailureInjections == 0U && maxSameAnomRun <= 20U)
                   ? "HEALTHY" : "ANOMALY_DETECTED");

    // 7. 切回 Observation 模式
    bool obsOk = sem.enterObservation(1000);
    log->status = 2U;
    xil_printf("[Done] enterObservation=%d SEM=%s rawStatus=0x%08X\r\n",
               obsOk ? 1 : 0, toString(sem.getSemState()), sem.readRawStatus());
    xil_printf("[DONE] ALL TESTS COMPLETED\r\n");

    while (true) {
        utils::Time::delayMs(1000);
    }
    return 0;
}
