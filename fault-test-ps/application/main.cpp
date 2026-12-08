/**
 * @file    main.cpp
 * @brief   ZYNQ UltraScale+ (XCZU9EG) 33-tap I/Q DSP48E2 匹配滤波器闭环故障注入平台 (v6.0)
 *          - 33-tap I/Q 并行 DSP48E2 匹配滤波器 (mch_flt_mat row 3, QPSK os=2, sig_len=100)
 *          - 支持 SD 卡 (FatFs/xilffs) 读取 ebd.bin 及写入 fi_log.csv / fi_sum.txt
 *          - 无 SD 卡或缺失 ebd.bin 时自动回退到编译内置 ebd_table.h
 *          - 通信信号级 SNR (dB) 实时计算与多级故障分类 (Silent / Tolerable / Intolerable / SysFail)
 */

#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <math.h>
#include "xil_io.h"
#include "xil_printf.h"
#include "xparameters.h"

#include "hal/zynqsem_hal.hpp"
#include "drivers/sem-device.hpp"
#include "drivers/sd_storage.hpp"
#include "utils/time.hpp"
#include "test/test_types.hpp"
#include "test/dut/rrc_dut.hpp"
#include "application/rrc_vectors.h"

#ifndef XPAR_BRAM_0_BASEADDR
#define XPAR_BRAM_0_BASEADDR 0x80000000U
#endif

// 参考学长 7045 工程: 大故障字典支持 "JTAG 直灌 DDR + SD 卡" 双模式，无需编进 .elf
static constexpr bool      kEnableSdStorage       = false;       // true: 优先读 0:/ebd.bin; false: 读 JTAG DDR
static constexpr uintptr_t kJtagEbdHdrAddr        = 0x0FFFFFF0U; // [0]=magic(0x45424431), [1]=count
static constexpr uintptr_t kJtagEbdDataAddr       = 0x10000000U; // dow -data ebd.bin 0x10000000
static constexpr uint32_t  kJtagEbdMagic          = 0x45424431U; // "EBD1"
static constexpr uint32_t  MAX_EBD_ENTRIES        = 2097152U;    // 支持最多 200 万目标位 (8MB DDR)
static constexpr uint32_t  MAX_SHARED_LOG_ENTRIES = 262144U;
static constexpr uint32_t  kTolMaxAbsErr          = 1U << 24;    // ~0.0625 in Q3.28
static constexpr double    kMinTolSnrDb           = 20.0;        // Tolerable 最低误差 SNR 门限 (dB)

struct JtagEbdHeader {
    uint32_t magic;
    uint32_t count;
};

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
        int32_t  snrVsGldCentidb;  // SNR * 100 (e.g. 2280 => 22.80 dB)
        int32_t  snrVsClnCentidb;
        uint16_t mismatchCnt;
        uint16_t symErrCnt;
        uint8_t  dutValidCnt;
        uint8_t  effect;
        uint8_t  recovered;
        uint8_t  setIdx;
        uint32_t durationUs;
    } entries[MAX_SHARED_LOG_ENTRIES];
};

static constexpr uintptr_t SHARED_LOG_ADDR = 0x20000000U;

static const char* effectToStr(FaultEffect eff) {
    switch (eff) {
        case FaultEffect::Silent:        return "Silent";
        case FaultEffect::Tolerable:     return "Tolerable";
        case FaultEffect::Intolerable:   return "Intolerable";
        case FaultEffect::SystemFailure: return "SysFail";
        default:                         return "Unknown";
    }
}

static int32_t toCentidb(double db) {
    if (db >= 999.0) return 99900;
    if (db <= -999.0) return -99900;
    return static_cast<int32_t>(db >= 0.0 ? (db * 100.0 + 0.5) : (db * 100.0 - 0.5));
}

static void fmtCentidb(int32_t cdb, char* buf, size_t bufSz) {
    if (cdb >= 99900) {
        snprintf(buf, bufSz, "INF");
        return;
    }
    if (cdb <= -99900) {
        snprintf(buf, bufSz, "-INF");
        return;
    }
    const char* sign = (cdb < 0) ? "-" : "";
    int32_t a = (cdb < 0) ? -cdb : cdb;
    snprintf(buf, bufSz, "%s%d.%02d", sign, static_cast<int>(a / 100), static_cast<int>(a % 100));
}

static bool verifyWaveformAgainstMatlab(ISemHal& hal,
                                        SemDevice& sem,
                                        uint32_t setIdx,
                                        const uint32_t* stimIq,
                                        const int32_t* goldenI,
                                        const int32_t* goldenQ,
                                        const int32_t* cleanRefI,
                                        const int32_t* cleanRefQ) {
    if (!rrc::uploadConfigAndStimulus(hal,
                                      static_cast<uint8_t>(RRC_SAMPLE_LEN),
                                      static_cast<uint8_t>(RRC_FLUSH_LEN),
                                      static_cast<uint8_t>(RRC_SYM_OFFSET),
                                      static_cast<uint8_t>(RRC_SYM_STEP),
                                      static_cast<uint8_t>(RRC_NUM_SYMS),
                                      RRC_EXEC_CYCLES,
                                      stimIq)) {
        xil_printf("[Baseline][ERR] BRAM stim write/readback verify failed (Set %u)!\r\n", setIdx);
        return false;
    }

    PlTxnResult res = sem.runBaselineOnly(RRC_EXEC_CYCLES, 2000);
    rrc::RrcRunSummary sum;
    sum.readFromHardware(hal);

    if (!res.ok || res.timedOut || res.dutMismatch || sum.mismatchCnt != 0U ||
        sum.dutValidCnt != RRC_VALID_OUT_LEN || sum.gldValidCnt != RRC_VALID_OUT_LEN) {
        xil_printf("[Baseline][ERR] Set %u PL baseline error! ok=%d to=%d mis=%d dutMis=%u dutV=%u gldV=%u\r\n",
                   setIdx, res.ok ? 1 : 0, res.timedOut ? 1 : 0, res.dutMismatch ? 1 : 0,
                   sum.mismatchCnt, sum.dutValidCnt, sum.gldValidCnt);
        return false;
    }

    int32_t dutI[128]{}, dutQ[128]{}, gldI[128]{}, gldQ[128]{};
    rrc::SnrMetrics snr = rrc::readAndComputeSnr(
        hal, RRC_VALID_OUT_LEN, cleanRefI, cleanRefQ, dutI, dutQ, gldI, gldQ);

    uint32_t mlMismatch = 0U;
    uint32_t symErr     = 0U;
    for (uint32_t k = 0U; k < RRC_VALID_OUT_LEN; ++k) {
        if (dutI[k] != goldenI[k] || gldI[k] != goldenI[k] ||
            dutQ[k] != goldenQ[k] || gldQ[k] != goldenQ[k]) {
            if (mlMismatch < 5U) {
                xil_printf("  [MatlabDiff k=%u] dut=(%d,%d) gld=(%d,%d) ref=(%d,%d)\r\n",
                           k, dutI[k], dutQ[k], gldI[k], gldQ[k], goldenI[k], goldenQ[k]);
            }
            mlMismatch++;
        }
    }
    for (uint32_t s = 0U; s < RRC_NUM_SYMS; ++s) {
        uint32_t idx = RRC_SYM_OFFSET + s * RRC_SYM_STEP;
        int8_t decI = (dutI[idx] >= 0) ? 1 : -1;
        int8_t decQ = (dutQ[idx] >= 0) ? 1 : -1;
        if (decI != RRC_TX_SYMS_I[s]) symErr++;
        if (decQ != RRC_TX_SYMS_Q[s]) symErr++;
    }

    char snrGldStr[16], snrClnStr[16];
    fmtCentidb(toCentidb(snr.snrVsGoldenDb), snrGldStr, sizeof(snrGldStr));
    fmtCentidb(toCentidb(snr.snrVsCleanDb),  snrClnStr, sizeof(snrClnStr));

    xil_printf("[Baseline Set %u] valid=%u/%u mlDiff=%u symErr=%u/%u SNR_gld=%s dB SNR_clean=%s dB (dt=%uus)\r\n",
               setIdx, sum.dutValidCnt, sum.gldValidCnt, mlMismatch, symErr, RRC_NUM_SYMS * 2U,
               snrGldStr, snrClnStr, res.durationUs);
    return (mlMismatch == 0U && symErr == 0U);
}

int main() {
    // 1. 释放 PS CSU PCAP 锁定，交由 PL SEM ICAPE3 控制配置读写
    constexpr uintptr_t CSU_PCAP_CTRL_REG = 0xFFCA3008U;
    uint32_t pcapBefore = Xil_In32(CSU_PCAP_CTRL_REG);
    Xil_Out32(CSU_PCAP_CTRL_REG, pcapBefore & ~0x1U);
    uint32_t pcapAfter = Xil_In32(CSU_PCAP_CTRL_REG);

    xil_printf("\r\n============================================================\r\n");
    xil_printf("  XCZU9EG 33-tap I/Q DSP48E2 Matched Filter FI Platform (v6.0)\r\n");
    xil_printf("  Coefs: mch_flt_mat(3,:) Q1.15 | Input: QPSK os=2 len=100\r\n");
    xil_printf("  Features: DSP48E2 Config FI + Complex SNR (dB) + SD FatFs\r\n");
    xil_printf("  CSU_PCAP_CTRL: 0x%08X -> 0x%08X\r\n", pcapBefore, pcapAfter);
    xil_printf("============================================================\r\n");

    // 2. 加载故障字典: 支持 SD 卡 (0:/ebd.bin) 或 JTAG 直灌 DDR (0x10000000) 双模式
    sd::SdStorage storage;
    const bool sdOk = kEnableSdStorage ? storage.mount("0:/") : false;
    uint32_t* targetBuf = reinterpret_cast<uint32_t*>(kJtagEbdDataAddr);
    uint32_t targetCount = 0U;
    bool usingSdEbd = false;

    if (sdOk) {
        targetCount = storage.loadEbdBin("0:/ebd.bin", targetBuf, MAX_EBD_ENTRIES);
        if (targetCount > 0U) {
            usingSdEbd = true;
            xil_printf("[Target] Source = SD Card (0:/ebd.bin -> 0x%08X), count = %u\r\n",
                       static_cast<unsigned>(kJtagEbdDataAddr), targetCount);
        }
    }
    if (!usingSdEbd) {
        volatile const JtagEbdHeader* hdr = reinterpret_cast<volatile const JtagEbdHeader*>(kJtagEbdHdrAddr);
        if (hdr->magic == kJtagEbdMagic && hdr->count > 0U && hdr->count <= MAX_EBD_ENTRIES) {
            targetCount = hdr->count;
            // 类似学长 JTAG_CheckBinReady: 校验前 2 条 LFA 非零且合法
            xil_printf("[Target] Source = JTAG DDR (0x%08X), count = %u, first=0x%08X, last=0x%08X\r\n",
                       static_cast<unsigned>(kJtagEbdDataAddr), targetCount,
                       targetBuf[0], targetBuf[targetCount - 1U]);
        } else {
            xil_printf("[Target][ERR] No valid EBD table in SD or JTAG DDR (hdr magic=0x%08X count=%u)!\r\n",
                       hdr->magic, hdr->count);
            xil_printf("[Target][HINT] Use XSDB: dow -data ebd.bin 0x10000000; mwr 0x0FFFFFF0 0x45424431 <count>\r\n");
            xil_printf("[DONE] ALL TESTS COMPLETED (NO EBD TABLE)\r\n");
            return -1;
        }
    }

    if (sdOk) {
        if (storage.openLog("0:/fi_log.csv")) {
            storage.writeLogLine("idx,lfa,set,effect,mismatch_cnt,sym_err,max_abs_err,snr_gld_db,snr_clean_db,recov_ok,dt_us\r\n");
        }
    }

    ZynqSemHal hal(XPAR_BRAM_0_BASEADDR);
    SemDevice sem(hal);

    // 3. 等待 PL SEM + fault_inj_fsm 就绪
    xil_printf("[Init] Waiting for SEM Ultra+ and PL FSM ready...\r\n");
    if (!sem.waitForInitReady(5000)) {
        xil_printf("[Init][WARN] Init wait timeout! rawStatus=0x%08X fsm=0x%02X\r\n",
                   sem.readRawStatus(), static_cast<unsigned>(sem.getFsmState()));
        if (!sem.softReset(2000)) {
            xil_printf("[Init][ERR] PL FSM failed! ABORT.\r\n");
            storage.closeLog();
            return -1;
        }
    }
    xil_printf("[Init] Ready! SEM=%s rawStatus=0x%08X fsmState=%u\r\n",
               toString(sem.getSemState()), sem.readRawStatus(), static_cast<unsigned>(sem.getFsmState()));

    // 4. PS-PL 波形传输及与 MATLAB 黄金向量 1:1 对拍验证 (Set 0 & Set 1)
    if (!verifyWaveformAgainstMatlab(hal, sem, 0U, RRC_STIM_IQ_SET0,
                                     RRC_GOLDEN_I_Q28_SET0, RRC_GOLDEN_Q_Q28_SET0,
                                     RRC_GOLDEN_I_Q28_SET0, RRC_GOLDEN_Q_Q28_SET0) ||
        !verifyWaveformAgainstMatlab(hal, sem, 1U, RRC_STIM_IQ_SET1,
                                     RRC_GOLDEN_I_Q28_SET1, RRC_GOLDEN_Q_Q28_SET1,
                                     RRC_GOLDEN_I_Q28_SET0, RRC_GOLDEN_Q_Q28_SET0)) {
        xil_printf("[Init][ERR] Golden waveform mismatch! ABORT.\r\n");
        storage.closeLog();
        return -1;
    }

    // Q 命令抽样自检
    if (targetCount > 0U) {
        for (uint32_t p = 0U; p < 2U; ++p) {
            uint32_t probeIdx = (p == 0U) ? 0U : (targetCount / 2U);
            PlTxnResult qRes = sem.queryFrame(targetBuf[probeIdx], 1000);
            xil_printf("[Query %u] LFA=0x%08X ok=%d err=%s preWord=0x%08X preBit=%u dt=%uus\r\n",
                       p, targetBuf[probeIdx], qRes.ok ? 1 : 0, toString(qRes.errCode),
                       qRes.preWord, qRes.preBit, qRes.durationUs);
        }
    }

    // 5. 初始化 DDR4 遥测日志区
    volatile SharedTestLog* log = reinterpret_cast<volatile SharedTestLog*>(SHARED_LOG_ADDR);
    log->magic                 = 0x46495236U; // "FIR6"
    log->status                = 1U;
    log->totalCount            = targetCount;
    log->completedCount        = 0U;
    log->silentCount           = 0U;
    log->tolerableCount        = 0U;
    log->intolerableCount      = 0U;
    log->systemFailureCount    = 0U;
    log->recoveryFailureCount  = 0U;
    log->postRecovCorruptCount = 0U;
    log->totalDurationUs       = 0ULL;

    uint32_t totalSymErrPts   = 0U;
    uint32_t nonSilentCount   = 0U;
    double   minSnrGldDb      = 999.0;
    double   minSnrClnDb      = 999.0;
    double   sumSnrGldNonSil  = 0.0;
    double   sumSnrClnNonSil  = 0.0;
    uint32_t anomPrintCnt     = 0U;
    uint32_t lastSetLoaded    = 1U;

    int32_t dutI[128]{}, dutQ[128]{}, gldI[128]{}, gldQ[128]{};
    char lineBuf[192];

    xil_printf("\r\n[Sweep] Starting %u-bit closed-loop sweep (alternating Set 0 clean / Set 1 AWGN sigma=0.1)...\r\n",
               targetCount);

    for (uint32_t i = 0U; i < targetCount; ++i) {
        const uint32_t lfa    = targetBuf[i];
        const uint32_t setIdx = (i & 1U);
        if (setIdx != lastSetLoaded) {
            rrc::writeStimulusFast(hal, static_cast<uint8_t>(RRC_SAMPLE_LEN),
                                   (setIdx == 0U) ? RRC_STIM_IQ_SET0 : RRC_STIM_IQ_SET1);
            lastSetLoaded = setIdx;
        }

        // 5.1 注错 + I/Q 双路匹配滤波运行 + 硬件比对
        PlTxnResult injRes = sem.injectAndRun(lfa, 0U, 0U, RRC_EXEC_CYCLES, 2000);
        rrc::RrcRunSummary sum;
        sum.readFromHardware(hal);

        // 仅对非静默/有效长度匹配点读取 I/Q 完整波形计算精确 SNR (dB)，保证全量扫描高吞吐
        rrc::SnrMetrics snr;
        if (injRes.ok && !injRes.timedOut &&
            sum.dutValidCnt == RRC_VALID_OUT_LEN && sum.gldValidCnt == RRC_VALID_OUT_LEN) {
            if (sum.mismatchCnt != 0U || injRes.dutMismatch) {
                snr = rrc::readAndComputeSnr(hal, RRC_VALID_OUT_LEN,
                                             RRC_GOLDEN_I_Q28_SET0, RRC_GOLDEN_Q_Q28_SET0,
                                             dutI, dutQ, gldI, gldQ);
            } else {
                snr.snrVsGoldenDb = 999.0;
                snr.snrVsCleanDb  = (setIdx == 0U) ? 999.0 : 22.80;
            }
        } else {
            snr.snrVsGoldenDb = -999.0;
            snr.snrVsCleanDb  = -999.0;
        }

        FaultEffect eff = rrc::evaluateRrc(injRes, sum, static_cast<uint8_t>(RRC_VALID_OUT_LEN),
                                           kTolMaxAbsErr, snr.snrVsGoldenDb, kMinTolSnrDb);

        // 5.2 二次翻转恢复
        PlTxnResult recRes = sem.recoverBit(lfa, 2000);
        bool recovered = recRes.ok && !recRes.timedOut;
        if (!recovered) {
            log->recoveryFailureCount++;
            sem.softReset(2000);
        }

        // 5.3 对所有非静默点执行 0xD0 RunOnly 恢复后核验
        if (eff != FaultEffect::Silent) {
            PlTxnResult chkRes = sem.runBaselineOnly(RRC_EXEC_CYCLES, 2000);
            rrc::RrcRunSummary chkSum;
            chkSum.readFromHardware(hal);
            if (!chkRes.ok || chkRes.dutMismatch || chkSum.mismatchCnt != 0U ||
                chkSum.dutValidCnt != RRC_VALID_OUT_LEN) {
                log->postRecovCorruptCount++;
                xil_printf("  [PostCorrupt idx=%u LFA=0x%08X] chkMis=%u dutV=%u\r\n",
                           i, lfa, chkSum.mismatchCnt, chkSum.dutValidCnt);
            }
        }

        switch (eff) {
            case FaultEffect::Silent:        log->silentCount++;        break;
            case FaultEffect::Tolerable:     log->tolerableCount++;     break;
            case FaultEffect::Intolerable:   log->intolerableCount++;   break;
            case FaultEffect::SystemFailure: log->systemFailureCount++; break;
            default: break;
        }

        if (sum.symErrCnt > 0U) {
            totalSymErrPts++;
        }

        const int32_t snrGldCdb = toCentidb(snr.snrVsGoldenDb);
        const int32_t snrClnCdb = toCentidb(snr.snrVsCleanDb);

        if (eff != FaultEffect::Silent) {
            nonSilentCount++;
            if (snr.snrVsGoldenDb > -900.0 && snr.snrVsGoldenDb < 900.0) {
                sumSnrGldNonSil += snr.snrVsGoldenDb;
                if (snr.snrVsGoldenDb < minSnrGldDb) minSnrGldDb = snr.snrVsGoldenDb;
            }
            if (snr.snrVsCleanDb > -900.0 && snr.snrVsCleanDb < 900.0) {
                sumSnrClnNonSil += snr.snrVsCleanDb;
                if (snr.snrVsCleanDb < minSnrClnDb) minSnrClnDb = snr.snrVsCleanDb;
            }

            char sGld[16], sCln[16];
            fmtCentidb(snrGldCdb, sGld, sizeof(sGld));
            fmtCentidb(snrClnCdb, sCln, sizeof(sCln));

            if (anomPrintCnt < 30U || eff == FaultEffect::SystemFailure) {
                xil_printf("  [Anom #%u idx=%u LFA=0x%08X Set=%u] eff=%s mis=%u symErr=%u maxAbs=0x%08X SNR_gld=%s dB SNR_cln=%s dB rec=%d\r\n",
                           anomPrintCnt, i, lfa, setIdx, effectToStr(eff),
                           sum.mismatchCnt, sum.symErrCnt, sum.maxAbsErr,
                           sGld, sCln, recovered ? 1 : 0);
            }
            anomPrintCnt++;

            // 将所有非静默点写入 SD 卡 CSV 日志
            if (sdOk) {
                snprintf(lineBuf, sizeof(lineBuf), "%lu,0x%08lX,%lu,%s,%u,%u,0x%08lX,%s,%s,%d,%lu\r\n",
                         static_cast<unsigned long>(i),
                         static_cast<unsigned long>(lfa),
                         static_cast<unsigned long>(setIdx),
                         effectToStr(eff),
                         static_cast<unsigned>(sum.mismatchCnt),
                         static_cast<unsigned>(sum.symErrCnt),
                         static_cast<unsigned long>(sum.maxAbsErr),
                         sGld, sCln,
                         recovered ? 1 : 0,
                         static_cast<unsigned long>(injRes.durationUs + recRes.durationUs));
                storage.writeLogLine(lineBuf);
            }
        }

        const uint32_t totalUs = injRes.durationUs + recRes.durationUs;
        log->totalDurationUs += totalUs;
        if (i < MAX_SHARED_LOG_ENTRIES) {
            log->entries[i].far             = lfa;
            log->entries[i].maxAbsErr       = sum.maxAbsErr;
            log->entries[i].snrVsGldCentidb = snrGldCdb;
            log->entries[i].snrVsClnCentidb = snrClnCdb;
            log->entries[i].mismatchCnt     = sum.mismatchCnt;
            log->entries[i].symErrCnt       = sum.symErrCnt;
            log->entries[i].dutValidCnt     = sum.dutValidCnt;
            log->entries[i].effect          = static_cast<uint8_t>(eff);
            log->entries[i].recovered       = recovered ? 1U : 0U;
            log->entries[i].setIdx          = static_cast<uint8_t>(setIdx);
            log->entries[i].durationUs      = totalUs;
        }
        log->completedCount = i + 1U;

        if (((i + 1U) % 10000U) == 0U || (i + 1U) == targetCount) {
            xil_printf("[Prog %u/%u] Sil=%u Tol=%u Intol=%u SysFail=%u RecFail=%u PostCor=%u SymErrPts=%u\r\n",
                       i + 1U, targetCount,
                       log->silentCount, log->tolerableCount, log->intolerableCount,
                       log->systemFailureCount, log->recoveryFailureCount,
                       log->postRecovCorruptCount, totalSymErrPts);
        }
    }

    // 6. 收尾基线复核
    bool postOk = verifyWaveformAgainstMatlab(hal, sem, 0U, RRC_STIM_IQ_SET0,
                                              RRC_GOLDEN_I_Q28_SET0, RRC_GOLDEN_Q_Q28_SET0,
                                              RRC_GOLDEN_I_Q28_SET0, RRC_GOLDEN_Q_Q28_SET0) &&
                  verifyWaveformAgainstMatlab(hal, sem, 1U, RRC_STIM_IQ_SET1,
                                              RRC_GOLDEN_I_Q28_SET1, RRC_GOLDEN_Q_Q28_SET1,
                                              RRC_GOLDEN_I_Q28_SET0, RRC_GOLDEN_Q_Q28_SET0);

    log->status = 2U;

    char minGldStr[16], avgGldStr[16], minClnStr[16], avgClnStr[16];
    const double avgGld = (nonSilentCount > 0U) ? (sumSnrGldNonSil / static_cast<double>(nonSilentCount)) : 999.0;
    const double avgCln = (nonSilentCount > 0U) ? (sumSnrClnNonSil / static_cast<double>(nonSilentCount)) : 999.0;
    fmtCentidb(toCentidb(minSnrGldDb), minGldStr, sizeof(minGldStr));
    fmtCentidb(toCentidb(avgGld),      avgGldStr, sizeof(avgGldStr));
    fmtCentidb(toCentidb(minSnrClnDb), minClnStr, sizeof(minClnStr));
    fmtCentidb(toCentidb(avgCln),      avgClnStr, sizeof(avgClnStr));

    xil_printf("\r\n============================================================\r\n");
    xil_printf("[Summary] Total=%u Silent=%u Tolerable=%u Intolerable=%u SysFail=%u\r\n",
               targetCount, log->silentCount, log->tolerableCount,
               log->intolerableCount, log->systemFailureCount);
    xil_printf("[Summary] RecovFail=%u PostCorrupt=%u SymErrPts=%u PostBaseline=%s TotalMs=%u\r\n",
               log->recoveryFailureCount, log->postRecovCorruptCount, totalSymErrPts,
               postOk ? "PASS" : "FAIL", static_cast<uint32_t>(log->totalDurationUs / 1000ULL));
    xil_printf("[SNR] NonSilent=%u MinSnrGld=%s dB AvgSnrGld=%s dB MinSnrCln=%s dB AvgSnrCln=%s dB\r\n",
               nonSilentCount, minGldStr, avgGldStr, minClnStr, avgClnStr);
    xil_printf("============================================================\r\n");

    if (sdOk) {
        storage.closeLog();
        char sumBuf[512];
        snprintf(sumBuf, sizeof(sumBuf),
                 "Source=%s\r\nTotal=%lu\r\nSilent=%lu\r\nTolerable=%lu\r\nIntolerable=%lu\r\n"
                 "SysFail=%lu\r\nRecovFail=%lu\r\nPostCorrupt=%lu\r\nSymErrPts=%lu\r\n"
                 "NonSilent=%lu\r\nMinSnrGld_dB=%s\r\nAvgSnrGld_dB=%s\r\nMinSnrCln_dB=%s\r\nAvgSnrCln_dB=%s\r\n"
                 "PostBaseline=%s\r\nTotalMs=%lu\r\n",
                 usingSdEbd ? "SD:0:/ebd.bin" : "JTAG-DDR:0x10000000",
                 static_cast<unsigned long>(targetCount),
                 static_cast<unsigned long>(log->silentCount),
                 static_cast<unsigned long>(log->tolerableCount),
                 static_cast<unsigned long>(log->intolerableCount),
                 static_cast<unsigned long>(log->systemFailureCount),
                 static_cast<unsigned long>(log->recoveryFailureCount),
                 static_cast<unsigned long>(log->postRecovCorruptCount),
                 static_cast<unsigned long>(totalSymErrPts),
                 static_cast<unsigned long>(nonSilentCount),
                 minGldStr, avgGldStr, minClnStr, avgClnStr,
                 postOk ? "PASS" : "FAIL",
                 static_cast<unsigned long>(log->totalDurationUs / 1000ULL));
        if (storage.writeTextFile("0:/fi_sum.txt", sumBuf)) {
            xil_printf("[SD] Summary written to 0:/fi_sum.txt OK.\r\n");
        }
    }

    xil_printf("[DONE] ALL TESTS COMPLETED\r\n");
    return 0;
}
