/**
 *******************************************************************************
 * @file    adder_dut.hpp
 * @brief   加法器待测单元 (Adder DUT) 硬件驱动与领域评估器 (XCZU9EG 适配版)
 *          对齐 fault-9eg 中 bram_ctrl.v 的寄存器映射：
 *          - 输入 1 (param1):     0x1C
 *          - 输入 2 (param2):     0x20
 *          - 输出   (dut_result): 0x30
 *          - 完成标志 (expired):   0x2C
 *******************************************************************************
 * @author  MekLi
 * @date    2026/11/17
 * @version 2.0
 *******************************************************************************
 */

#ifndef ZYNQ_FAULT_TEST_ADDER_DUT_HPP
#define ZYNQ_FAULT_TEST_ADDER_DUT_HPP

#include "test/idut_driver.hpp"
#include "xil_io.h"
#include <string.h>

namespace adder {

struct AdderInput {
    uint32_t a{1};
    uint32_t b{2};
};

struct AdderMetrics {
    uint32_t expectedSum{0};
    uint32_t actualSum{0};
    int32_t  diff{0};
};

class AdderDutDriver : public IDutDriver {
private:
    uintptr_t baseAddr_{0};
    bool      isHardware_{false};
    uint32_t  opA_{0};
    uint32_t  opB_{0};
    uint32_t  result_{0};
    bool      done_{false};

    // 对齐 fault-9eg 的寄存器物理偏移 (字节寻址)
    static constexpr uint32_t kOffsetInput1   = 0x1C; // param1
    static constexpr uint32_t kOffsetInput2   = 0x20; // param2
    static constexpr uint32_t kOffsetOutput   = 0x30; // dut_result
    static constexpr uint32_t kOffsetExpired  = 0x2C; // expired_cycle
    static constexpr uint32_t kOffsetResetRtl = 0x10; // reset_rtl

public:
    explicit AdderDutDriver(uintptr_t baseAddr = 0, bool isHardware = false)
        : baseAddr_(baseAddr), isHardware_(isHardware) {}

    void reset() override {
        opA_    = 0;
        opB_    = 0;
        result_ = 0;
        done_   = false;
        if (isHardware_ && baseAddr_ != 0) {
            Xil_Out32(baseAddr_ + kOffsetInput1, 0);
            Xil_Out32(baseAddr_ + kOffsetInput2, 0);
            // 脉冲复位 PL 逻辑
            Xil_Out32(baseAddr_ + kOffsetResetRtl, 1);
            Xil_Out32(baseAddr_ + kOffsetResetRtl, 0);
        }
    }

    void sendInput(ByteSpan byteSpan) override {
        if (!byteSpan.empty() && byteSpan.size() >= sizeof(AdderInput)) {
            const auto* input = reinterpret_cast<const AdderInput*>(byteSpan.data());
            opA_ = input->a;
            opB_ = input->b;

            if (isHardware_ && baseAddr_ != 0) {
                Xil_Out32(baseAddr_ + kOffsetInput1, opA_);
                Xil_Out32(baseAddr_ + kOffsetInput2, opB_);
            }
        }
    }

    void stepClock(uint32_t cycles = 1) override {
        (void)cycles;
        if (isHardware_ && baseAddr_ != 0) {
            // 等待 FIM 执行完成 (expired_cycle == 1) 或超时
            for (int i = 0; i < 10000; ++i) {
                if ((Xil_In32(baseAddr_ + kOffsetExpired) & 0x1) != 0) {
                    break;
                }
            }
            result_ = Xil_In32(baseAddr_ + kOffsetOutput);
        } else {
            result_ = opA_ + opB_;
        }
        done_ = true;
    }

    bool isDone(utils::Timeout timeout) override {
        (void)timeout;
        return done_;
    }

    size_t getOutput(void* buff, size_t len) override {
        if (buff != nullptr && len >= sizeof(uint32_t)) {
            memcpy(buff, &result_, sizeof(uint32_t));
            return sizeof(uint32_t);
        }
        return 0;
    }
};

class AdderEvaluator : public IDutEvaluator<AdderMetrics> {
public:
    EvaluationResult<AdderMetrics> evaluate(ByteSpan golden, ByteSpan actual) override {
        AdderMetrics metrics{};

        if (golden.size() < sizeof(uint32_t) || actual.size() < sizeof(uint32_t)) {
            return EvaluationResult<AdderMetrics>(FaultEffect::SystemFailure, metrics);
        }

        uint32_t goldenVal = 0;
        uint32_t actualVal = 0;
        memcpy(&goldenVal, golden.data(), sizeof(uint32_t));
        memcpy(&actualVal, actual.data(), sizeof(uint32_t));

        metrics.expectedSum = goldenVal;
        metrics.actualSum   = actualVal;
        metrics.diff        = static_cast<int32_t>(actualVal - goldenVal);

        if (actualVal == goldenVal) {
            return EvaluationResult<AdderMetrics>(FaultEffect::Silent, metrics);
        } else if (metrics.diff == 1 || metrics.diff == -1) {
            return EvaluationResult<AdderMetrics>(FaultEffect::Tolerable, metrics);
        } else {
            return EvaluationResult<AdderMetrics>(FaultEffect::Intolerable, metrics);
        }
    }
};

} // namespace adder

#endif // ZYNQ_FAULT_TEST_ADDER_DUT_HPP
