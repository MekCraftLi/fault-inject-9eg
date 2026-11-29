/**
 *******************************************************************************
 * @file    main.cpp
 * @brief   ZYNQ UltraScale+ (XCZU9EG) PS-PL Closed-Loop Fault Injection App
 *          Matches PL hardware: bram_ctrl + fault_inj_fsm + sem_query_ctrl + dut_runner
 *******************************************************************************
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
#include "application/ebd_table.h"

#ifndef XPAR_BRAM_0_BASEADDR
#define XPAR_BRAM_0_BASEADDR 0x80000000U
#endif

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
    uint32_t baselineGolden;
    uint32_t baselineActual;
    struct Entry {
        uint32_t far;
        uint32_t expected;
        uint32_t actual;
        int32_t  diff;
        uint32_t effect;
        uint32_t recovered;
        uint32_t durationUs;
    } entries[8192];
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

int main() {
    // 1. Release CSU PCAP lock so PL SEM ICAPE3 owns configuration read/write
    constexpr uintptr_t CSU_PCAP_CTRL_REG = 0xFFCA3008U;
    uint32_t pcapBefore = Xil_In32(CSU_PCAP_CTRL_REG);
    Xil_Out32(CSU_PCAP_CTRL_REG, pcapBefore & ~0x1U);
    uint32_t pcapAfter = Xil_In32(CSU_PCAP_CTRL_REG);

    xil_printf("\r\n============================================================\r\n");
    xil_printf("  XCZU9EG Closed-Loop SEM Fault Injection Platform (v4.0)\r\n");
    xil_printf("  Targets: %u bits (EBD + LL extracted from top.ll/top.ebd)\r\n", ALL_TARGET_COUNT);
    xil_printf("  CSU_PCAP_CTRL: 0x%08X -> 0x%08X\r\n", pcapBefore, pcapAfter);
    xil_printf("============================================================\r\n");

    ZynqSemHal hal(XPAR_BRAM_0_BASEADDR);
    SemDevice sem(hal);

    // 2. Wait for PL SEM + fault_inj_fsm initialization with strict timeout
    xil_printf("[Init] Waiting for SEM Ultra+ and PL FSM ready...\r\n");
    if (!sem.waitForInitReady(5000)) {
        xil_printf("[Init][WARN] Init wait timeout! rawStatus=0x%08X fsm=0x%02X ack=0x%08X\r\n",
                   sem.readRawStatus(),
                   static_cast<unsigned>(sem.getFsmState()),
                   sem.readRawAckResult());
        xil_printf("[Init] Attempting PL softReset...\r\n");
        if (!sem.softReset(2000)) {
            xil_printf("[Init][ERR] PL FSM failed to become ready! rawStatus=0x%08X fsm=0x%02X\r\n",
                       sem.readRawStatus(),
                       static_cast<unsigned>(sem.getFsmState()));
            xil_printf("[DONE] ALL TESTS COMPLETED (ABORTED)\r\n");
            return -1;
        }
    }

    xil_printf("[Init] Ready! SEM=%s rawStatus=0x%08X fsmState=%u\r\n",
               toString(sem.getSemState()),
               sem.readRawStatus(),
               static_cast<unsigned>(sem.getFsmState()));

    // 3. Initial 'Q' command sanity checks on EBD target[0] and LL result[0] target[48]
    const uint32_t probeLfas[2] = { ALL_TARGETS[0].far, ALL_TARGETS[ALL_TARGET_COUNT > 48U ? 48U : 0U].far };
    for (size_t p = 0; p < 2; ++p) {
        PlTxnResult qRes = sem.queryFrame(probeLfas[p], 1000);
        xil_printf("[Query %u] LFA=0x%08X ok=%d err=%s preWord=0x%08X preBit=%u dt=%uus\r\n",
                   static_cast<unsigned>(p),
                   probeLfas[p],
                   qRes.ok ? 1 : 0,
                   toString(qRes.errCode),
                   qRes.preWord,
                   qRes.preBit,
                   qRes.durationUs);
    }

    // 4. Initialize shared DDR telemetry block
    volatile SharedTestLog* log = reinterpret_cast<volatile SharedTestLog*>(SHARED_LOG_ADDR);
    log->magic                = 0x53454D31U;
    log->status               = 1;
    log->totalCount           = ALL_TARGET_COUNT;
    log->completedCount       = 0;
    log->silentCount          = 0;
    log->tolerableCount       = 0;
    log->intolerableCount     = 0;
    log->systemFailureCount   = 0;
    log->recoveryFailureCount = 0;
    log->baselineGolden       = 0x99999999U;
    log->baselineActual       = 0x99999999U;

    TestSummary summary{};

    xil_printf("\r\n-------------------------------------------------------------------------------------------------------------\r\n");
    xil_printf("| Idx   | Frm   | W:B   | LFA        | Flip | PreWord->PostWord | FC | DUT->Gld          | Effect      | Recov | us    |\r\n");
    xil_printf("|-------+-------+-------+------------+------+-------------------+----+-------------------+-------------+-------+-------|\r\n");

    // 5. Run closed-loop fault injection and recovery across all targets
    for (uint32_t i = 0; i < ALL_TARGET_COUNT; ++i) {
        const PBlockTarget& tgt = ALL_TARGETS[i];
        const uint32_t param1 = ((i & 1U) == 0U) ? 0x12345678U : 0xFFFFFFFFU;
        const uint32_t param2 = ((i & 1U) == 0U) ? 0x87654321U : 0x00000001U;

        PlTxnResult inj = sem.injectAndRun(tgt.far, param1, param2, 10, 2000);

        FaultEffect eff = FaultEffect::Silent;
        int32_t diff = 0;
        if (!inj.ok || inj.timedOut) {
            eff = FaultEffect::SystemFailure;
        } else if (inj.dutMismatch) {
            diff = static_cast<int32_t>(inj.dutResult - inj.goldenResult);
            eff = (diff == 1 || diff == -1) ? FaultEffect::Tolerable : FaultEffect::Intolerable;
        }

        // Recover flipped bit unless injection never flipped any bit
        bool recovered = true;
        if (inj.errCode != PlErrCode::NoFlip && inj.errCode != PlErrCode::PsTimeout && !inj.timedOut) {
            PlTxnResult rec = sem.recoverBit(tgt.far, 2000);
            recovered = rec.ok;
            if (!recovered) {
                xil_printf("[WARN] Recover failed idx=%u LFA=0x%08X err=%s failCnt=%u pre=%u post=%u\r\n",
                           i + 1, tgt.far, toString(rec.errCode), rec.failCount, rec.preBit, rec.postBit);
            }
        }

        uint32_t totalUs = inj.durationUs;
        summary.record(eff, totalUs, recovered);

        log->completedCount = i + 1;
        if (i < 8192U) {
            log->entries[i].far        = tgt.far;
            log->entries[i].expected   = inj.goldenResult;
            log->entries[i].actual     = inj.dutResult;
            log->entries[i].diff       = diff;
            log->entries[i].effect     = static_cast<uint32_t>(eff);
            log->entries[i].recovered  = recovered ? 1U : 0U;
            log->entries[i].durationUs = totalUs;
        }
        switch (eff) {
            case FaultEffect::Silent:        log->silentCount++; break;
            case FaultEffect::Tolerable:     log->tolerableCount++; break;
            case FaultEffect::Intolerable:   log->intolerableCount++; break;
            case FaultEffect::SystemFailure: log->systemFailureCount++; break;
        }
        if (!recovered) {
            log->recoveryFailureCount++;
        }

        if (!inj.ok || !recovered || eff != FaultEffect::Silent) {
            xil_printf("| %4u/%-4u | %5u | %2u:%-2u | 0x%08X | %u->%u | %08X->%08X | %2u | %08X/%08X | %-11s | %-5s | %5u |\r\n",
                       i + 1, ALL_TARGET_COUNT,
                       static_cast<unsigned>(tgt.frame),
                       static_cast<unsigned>(tgt.word),
                       static_cast<unsigned>(tgt.bit),
                       tgt.far,
                       inj.preBit, inj.postBit,
                       inj.preWord, inj.postWord,
                       inj.failCount,
                       inj.dutResult, inj.goldenResult,
                       (!inj.ok) ? toString(inj.errCode) : effectToStr(eff),
                       recovered ? "PASS" : "FAIL",
                       totalUs);
        } else if (((i + 1U) % 500U) == 0U || (i + 1U) == ALL_TARGET_COUNT) {
            xil_printf("[Progress] %4u/%u Silent=%u Tolerable=%u Intolerable=%u SysFail=%u RecovFail=%u\r\n",
                       i + 1U, ALL_TARGET_COUNT,
                       summary.silentInjections,
                       summary.tolerableInjections,
                       summary.intolerableInjections,
                       summary.systemFailureInjections,
                       summary.recoveryFailures);
        }
    }

    xil_printf("-------------------------------------------------------------------------------------------------------------\r\n");
    xil_printf("[Summary] Total=%u Silent=%u Tolerable=%u Intolerable=%u SysFail=%u RecovFail=%u TotalUs=%u\r\n",
               summary.totalInjections,
               summary.silentInjections,
               summary.tolerableInjections,
               summary.intolerableInjections,
               summary.systemFailureInjections,
               summary.recoveryFailures,
               summary.totalDurationUs);

    // 6. Switch SEM back to Observation mode
    bool obsOk = sem.enterObservation(1000);
    log->status = 2;
    xil_printf("[Done] enterObservation=%d SEM=%s rawStatus=0x%08X\r\n",
               obsOk ? 1 : 0,
               toString(sem.getSemState()),
               sem.readRawStatus());
    xil_printf("[DONE] ALL TESTS COMPLETED\r\n");

    while (true) {
        utils::Time::delayMs(1000);
    }

    return 0;
}
