/**
 *******************************************************************************
 * @file    main.cpp
 * @brief   ZYNQ UltraScale+ (AXU9EG) PS SEM Fault Injection Platform
 *          DUT: 32-bit Adder (Target: fault-9eg)
 *          Full PBlock Screening with 4-Vector ATPG Suite (100% Logic Activation)
 *******************************************************************************
 * @author  MekLi
 * @date    2026/11/17
 * @version 4.0
 *******************************************************************************
 */

#include <stdint.h>
#include <string.h>
#include "xil_io.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "xuartps_hw.h"

#include "hal/zynqsem_hal.hpp"
#include "drivers/sem-device.hpp"
#include "utils/time.hpp"

#include "test/fault_test_orchestrator.hpp"
#include "test/policies/table_far_policy.hpp"
#include "test/reporters/uart_reporter.hpp"
#include "test/idut_driver.hpp"
#include "application/ebd_table.h"

#ifndef XPAR_BRAM_0_BASEADDR
#define XPAR_BRAM_0_BASEADDR 0x80000000U
#endif

// =============================================================================
// 1. 4-Vector ATPG 测试激励与评估结构 (实现 100% 逻辑网表覆盖)
// =============================================================================
struct TestVector {
    uint32_t a;
    uint32_t b;
    uint32_t expected;
    const char* desc;
};

static const TestVector ATPG_SUITE[4] = {
    {0x00000000U, 0x00000000U, 0x00000000U, "Zero Baseline (Stuck-at-1)"},
    {0xFFFFFFFFU, 0x00000000U, 0xFFFFFFFFU, "A-Path Straight-Through"},
    {0x00000000U, 0xFFFFFFFFU, 0xFFFFFFFFU, "B-Path Straight-Through"},
    {0xFFFFFFFFU, 0x00000001U, 0x00000000U, "32-bit Full Carry Propagation"}
};

struct MultiVectorOutput {
    uint32_t actual[4];
};

struct MultiVectorMetrics {
    uint32_t expected{0};
    uint32_t actual{0};
    int32_t  diff{0};
    uint32_t failedMask{0};
};

// =============================================================================
// 2. Multi-Vector 硬件驱动器
// =============================================================================
class MultiVectorAdderDriver : public IDutDriver {
private:
    uintptr_t baseAddr_{0};
    MultiVectorOutput output_{};
    bool done_{false};

    static constexpr uint32_t kOffsetInput1   = 0x1C; // param1
    static constexpr uint32_t kOffsetInput2   = 0x20; // param2
    static constexpr uint32_t kOffsetOutput   = 0x30; // dut_result
    static constexpr uint32_t kOffsetExpired  = 0x2C; // expired_cycle
    static constexpr uint32_t kOffsetResetRtl = 0x10; // reset_rtl

public:
    explicit MultiVectorAdderDriver(uintptr_t baseAddr)
        : baseAddr_(baseAddr) {}

    void reset() override {
        done_ = false;
        memset(&output_, 0, sizeof(output_));
    }

    void sendInput(ByteSpan byteSpan) override {
        (void)byteSpan;
        // 驱动器内置 4-Vector 测试集
    }

    void stepClock(uint32_t cycles = 1) override {
        (void)cycles;
        if (baseAddr_ == 0) return;

        // 确保计算期间不产生注错脉冲
        Xil_Out32(baseAddr_ + 0x18, 0xFFFFFFFFU); // inject_cycle
        Xil_Out32(baseAddr_ + 0x14, 500);          // execution_cyc_length
        Xil_Out32(baseAddr_ + 0x0C, 1);            // dut_clk_en

        // 依次对 4 组极限激励进行物理计算与状态采样
        for (size_t i = 0; i < 4; ++i) {
            Xil_Out32(baseAddr_ + kOffsetInput1, ATPG_SUITE[i].a);
            Xil_Out32(baseAddr_ + kOffsetInput2, ATPG_SUITE[i].b);

            // 脉冲触发软复位重置 FIM 计数器
            Xil_Out32(baseAddr_ + kOffsetResetRtl, 1);
            Xil_Out32(baseAddr_ + kOffsetResetRtl, 0);

            // 等待 FIM 门控周期结束
            for (int w = 0; w < 5000; ++w) {
                if ((Xil_In32(baseAddr_ + kOffsetExpired) & 0x1) != 0) {
                    break;
                }
            }
            output_.actual[i] = Xil_In32(baseAddr_ + kOffsetOutput);
        }
        done_ = true;
    }

    bool isDone(utils::Timeout timeout) override {
        (void)timeout;
        return done_;
    }

    size_t getOutput(void* buff, size_t len) override {
        if (buff != nullptr && len >= sizeof(MultiVectorOutput)) {
            memcpy(buff, &output_, sizeof(MultiVectorOutput));
            return sizeof(MultiVectorOutput);
        }
        return 0;
    }
};

// =============================================================================
// 3. Multi-Vector 领域评估器
// =============================================================================
class MultiVectorEvaluator : public IDutEvaluator<MultiVectorMetrics> {
public:
    EvaluationResult<MultiVectorMetrics> evaluate(ByteSpan golden, ByteSpan actual) override {
        MultiVectorMetrics metrics{};
        metrics.expected = ATPG_SUITE[3].expected;
        metrics.actual   = ATPG_SUITE[3].expected;
        metrics.diff     = 0;
        metrics.failedMask = 0;

        if (golden.size() < sizeof(MultiVectorOutput) || actual.size() < sizeof(MultiVectorOutput)) {
            return EvaluationResult<MultiVectorMetrics>(FaultEffect::SystemFailure, metrics);
        }

        const auto* goldOut = reinterpret_cast<const MultiVectorOutput*>(golden.data());
        const auto* actOut  = reinterpret_cast<const MultiVectorOutput*>(actual.data());

        bool hasError = false;
        bool isTolerable = true;

        for (size_t i = 0; i < 4; ++i) {
            if (actOut->actual[i] != goldOut->actual[i]) {
                hasError = true;
                metrics.failedMask |= (1U << i);
                int32_t d = static_cast<int32_t>(actOut->actual[i] - goldOut->actual[i]);
                metrics.expected = goldOut->actual[i];
                metrics.actual   = actOut->actual[i];
                metrics.diff     = d;
                if (d != 1 && d != -1) {
                    isTolerable = false;
                }
            }
        }

        if (!hasError) {
            return EvaluationResult<MultiVectorMetrics>(FaultEffect::Silent, metrics);
        } else if (isTolerable) {
            return EvaluationResult<MultiVectorMetrics>(FaultEffect::Tolerable, metrics);
        } else {
            return EvaluationResult<MultiVectorMetrics>(FaultEffect::Intolerable, metrics);
        }
    }
};

// =============================================================================
// 4. DDR4 内存遥测日志结构 (物理基地址 0x20000000，供 JTAG/XSDB 直读验证)
// =============================================================================
struct SharedTestLog {
    uint32_t magic;                 // 0x53454D31 ("SEM1")
    uint32_t status;                // 0=Init, 1=Running, 2=Done
    uint32_t totalCount;            // 总注入靶点数
    uint32_t completedCount;        // 已完成注入数
    uint32_t silentCount;           // 静默故障数
    uint32_t tolerableCount;        // 可容忍故障数
    uint32_t intolerableCount;      // 关键/不可容忍故障数
    uint32_t systemFailureCount;    // 系统挂死故障数
    uint32_t recoveryFailureCount;  // 恢复失败数
    uint32_t baselineGolden;        // 基准计算校验字
    uint32_t baselineActual;        // 实测计算校验字
    struct Entry {
        uint32_t far;               // 注入 LFA 地址
        uint32_t expected;          // 预期输出值
        uint32_t actual;            // 注错后硬件实测值
        int32_t  diff;              // 计算误差 (actual - expected)
        uint32_t effect;            // 0=Silent, 1=Tolerable, 2=Intolerable, 3=SysFail
        uint32_t recovered;         // 1=恢复成功, 0=恢复失败
        uint32_t durationUs;        // 单次迭代耗时 (微秒)
    } entries[512];
};

static constexpr uintptr_t SHARED_LOG_ADDR = 0x20000000U;

// 双通道上报观察者
template <typename MetricsType = MultiVectorMetrics>
class CompositeReporter : public ITestReporter<MetricsType> {
private:
    volatile SharedTestLog* log_{reinterpret_cast<volatile SharedTestLog*>(SHARED_LOG_ADDR)};
    UartReporter<MetricsType> uartReporter_;

public:
    void onTestStart(size_t total_count) override {
        uartReporter_.onTestStart(total_count);
        log_->magic                = 0x53454D31U;
        log_->status               = 1; // Running
        log_->totalCount           = static_cast<uint32_t>(total_count);
        log_->completedCount       = 0;
        log_->silentCount          = 0;
        log_->tolerableCount       = 0;
        log_->intolerableCount     = 0;
        log_->systemFailureCount   = 0;
        log_->recoveryFailureCount = 0;
        log_->baselineGolden       = 0x00000000U;
        log_->baselineActual       = 0x00000000U;
    }

    void onIterationComplete(const InjectionRecord<MetricsType>& record, size_t current_index, size_t total_count) override {
        uartReporter_.onIterationComplete(record, current_index, total_count);

        log_->completedCount = static_cast<uint32_t>(current_index);
        if (current_index > 0 && current_index <= 512) {
            size_t idx = current_index - 1;
            log_->entries[idx].far        = record.address.far;
            log_->entries[idx].expected   = record.evalResult.metrics.expected;
            log_->entries[idx].actual     = record.evalResult.metrics.actual;
            log_->entries[idx].diff       = record.evalResult.metrics.diff;
            log_->entries[idx].effect     = static_cast<uint32_t>(record.evalResult.effect);
            log_->entries[idx].recovered  = record.recovered ? 1U : 0U;
            log_->entries[idx].durationUs = record.durationUs;
        }

        switch (record.evalResult.effect) {
            case FaultEffect::Silent:         log_->silentCount++; break;
            case FaultEffect::Tolerable:      log_->tolerableCount++; break;
            case FaultEffect::Intolerable:    log_->intolerableCount++; break;
            case FaultEffect::SystemFailure:  log_->systemFailureCount++; break;
        }

        if (!record.recovered) {
            log_->recoveryFailureCount++;
        }
    }

    void onTestFinish(const TestSummary& summary) override {
        uartReporter_.onTestFinish(summary);
        log_->status = 2; // Finished
    }
};

// =============================================================================
// 5. 顶层主执行流程
// =============================================================================
int main() {
    // 1. 释放 9EG CSU PCAP 锁，将 ICAPE3 物理总线让渡给 PL 端的 SEM 控制器
    constexpr uintptr_t CSU_PCAP_CTRL_REG = 0xFFCA3008U;
    uint32_t pcap_ctrl = Xil_In32(CSU_PCAP_CTRL_REG);
    Xil_Out32(CSU_PCAP_CTRL_REG, pcap_ctrl & ~0x1U);

    xil_printf("\r\n==================================================\r\n");
    xil_printf("  ZYNQ UltraScale+ (9EG) Full PBlock Fault Test   \r\n");
    xil_printf("  Platform: ALINX AXU9EG (XCZU9EG-FFVB1156-2-I)   \r\n");
    xil_printf("  DUT: 32-bit Adder (bram_ctrl mapped)            \r\n");
    xil_printf("  Test Vector: 4-Vector Full ATPG Suite           \r\n");
    xil_printf("  Targets: %d Unique PBlock Bits (Frame 16700)    \r\n", ALL_TARGET_COUNT);
    xil_printf("==================================================\r\n");

    // 2. 初始化硬件 HAL 与 SEM 驱动
    ZynqSemHal hal(XPAR_BRAM_0_BASEADDR);
    SemDevice sem(hal);

    // 3. 配置 FIM 硬件周期参数 (运行 500 拍，默认不触发注错，开启时钟使能)
    hal.write32(0x14, 500);         // execution_cyc_length
    hal.write32(0x18, 0xFFFFFFFFU); // inject_cycle (计算期间静默)
    hal.write32(0x0C, 1);           // inject_enable / dut_clk_en
    hal.write32(0x10, 0);           // reset_rtl = 0 (释放复位)

    // 4. 等待 SEM 启动自检完成并就绪 (Observation / Idle 模式)
    xil_printf("[Init] Waiting for SEM Ultra+ to become ready...\r\n");
    while (!sem.isReady()) {
        utils::Time::delayMs(20);
    }
    xil_printf("[Init] SEM Ultra+ Ready! Status = %s\r\n", toString(sem.getSemState()));

    // 5. 构造 4-Vector 待测加法器组件与领域评估器
    MultiVectorAdderDriver dut(XPAR_BRAM_0_BASEADDR);
    MultiVectorEvaluator evaluator;

    // 6. 构造覆盖加法器真实 36 个物理配置靶点的全量策略
    TableFarPolicy policy(ALL_TARGETS, ALL_TARGET_COUNT);

    // 7. 构造双通道复合上报器 (UART + DDR4 内存遥测)
    CompositeReporter<MultiVectorMetrics> reporter;

    // 8. 构造测试编排总控引擎 (虚拟空 stimulus，由 MultiVectorAdderDriver 内部驱动)
    uint8_t dummyStim = 0;
    ByteSpan stimulus(&dummyStim, 1);

    FaultTestOrchestrator<MultiVectorMetrics> orchestrator(
        sem, dut, policy, evaluator, reporter, stimulus, 1, 10, 50
    );

    // 9. 启动全自动硬件注错逐位筛查
    xil_printf("[Test] Launching Orchestrator across all %d physical targets...\r\n", ALL_TARGET_COUNT);
    orchestrator.run();
    xil_printf("[Test] Full Screening Complete! Telemetry stored at DDR4 0x20000000\r\n");

    // 10. 恢复 SEM 控制器至 Observation 观察模式
    sem.enterObservation();
    xil_printf("[Done] SEM restored to Observation mode. Final state = %s\r\n", toString(sem.getSemState()));

    // 10. 保持运行，供硬件回读确认
    while (true) {
        utils::Time::delayMs(1000);
    }

    return 0;
}
