/**
 *******************************************************************************
 * @file    sem-device.hpp
 * @brief   SEM 硬件外设专用控制器驱动 (UltraScale+ / 9EG 适配版)
 *******************************************************************************
 * @author  MekLi
 * @date    2026/11/17
 * @version 3.0
 *******************************************************************************
 */

#ifndef ZYNQ_FAULT_TEST_SEM_DEVICE_HPP
#define ZYNQ_FAULT_TEST_SEM_DEVICE_HPP

#include <stdint.h>
#include "sem-types.hpp"
#include "hal/isem_hal.h"
#include "utils/time.hpp"

class SemDevice {
private:
    ISemHal& hal_;

    // 对齐 fault-9eg 中 bram_ctrl.v 的寄存器映射
    static constexpr uint32_t kOffsetIaLower       = 0x00; // 32位 LFA 物理地址
    static constexpr uint32_t kOffsetIaUpper       = 0x04; // 8位 指令高字节 (Opcode + SLR)
    static constexpr uint32_t kOffsetInjStrobe      = 0x08; // 1位 注入选通脉冲
    static constexpr uint32_t kOffsetInjEnable      = 0x0C; // 1位 注入总使能 / dut_clk_en
    static constexpr uint32_t kOffsetResetRtl       = 0x10; // 1位 系统软复位
    static constexpr uint32_t kOffsetExecutionLen   = 0x14; // FIM 执行周期
    static constexpr uint32_t kOffsetInjCycle       = 0x18; // FIM 注入周期
    static constexpr uint32_t kOffsetStatus         = 0x24; // 状态组合字

public:
    explicit SemDevice(ISemHal& hal) : hal_(hal) {}

    SemDevice(const SemDevice&) = delete;
    SemDevice& operator=(const SemDevice&) = delete;

    /**
     * @brief 获取当前 SEM 硬件状态强类型
     */
    SemState getSemState() const {
        uint32_t raw = hal_.read32(kOffsetStatus);
        return parseSemState(raw);
    }

    /**
     * @brief 检查当前硬件是否处于 Observation 观察状态
     */
    bool isObservation() const {
        return (getSemState() == SemState::Observation);
    }

    /**
     * @brief 检查当前硬件是否处于 Idle 空闲状态
     */
    bool isIdle() const {
        return (getSemState() == SemState::Idle);
    }

    /**
     * @brief 检查当前硬件是否就绪 (Observation 或 Idle)
     */
    bool isReady() const {
        SemState s = getSemState();
        return (s == SemState::Observation || s == SemState::Idle);
    }

    /**
     * @brief 切换 SEM 控制器至 Idle 空闲状态 (PG187 规范：注错前必须处于 Idle)
     */
    bool enterIdle() {
        if (isIdle()) return true;

        hal_.write32(kOffsetIaUpper, static_cast<uint32_t>(SemCmd::Idle)); // 0xE0
        hal_.write32(kOffsetIaLower, 0);
        hal_.write32(kOffsetInjEnable, 1);
        hal_.write32(kOffsetInjCycle, 1);
        hal_.write32(kOffsetExecutionLen, 2000);
        hal_.write32(kOffsetResetRtl, 1);
        hal_.write32(kOffsetResetRtl, 0);

        utils::Time::delayMs(20);
        return isIdle();
    }

    /**
     * @brief 切换 SEM 控制器至 Observation 观察状态
     */
    bool enterObservation() {
        if (isObservation()) return true;

        hal_.write32(kOffsetIaUpper, static_cast<uint32_t>(SemCmd::Observation)); // 0xA0
        hal_.write32(kOffsetIaLower, 0);
        hal_.write32(kOffsetInjEnable, 1);
        hal_.write32(kOffsetInjCycle, 1);
        hal_.write32(kOffsetExecutionLen, 2000);
        hal_.write32(kOffsetResetRtl, 1);
        hal_.write32(kOffsetResetRtl, 0);

        utils::Time::delayMs(20);
        return isObservation();
    }

    /**
     * @brief 触发物理注错 / 翻转恢复 (UltraScale+ 44位 LFA 格式，Opcode 0xC0)
     * @param lfaAddress 目标配置帧线性物理地址 (LFA)
     */
    bool trigger(uint32_t lfaAddress, SemCmd cmd = SemCmd::InjectErr) {
        // PG187 规范：注错指令必须在 Idle 模式下下发
        if (!isIdle()) {
            if (!enterIdle()) {
                return false;
            }
        }

        hal_.write32(kOffsetIaUpper, static_cast<uint32_t>(cmd)); // 0xC0
        hal_.write32(kOffsetIaLower, lfaAddress);
        hal_.write32(kOffsetInjEnable, 1);
        hal_.write32(kOffsetInjCycle, 1);
        hal_.write32(kOffsetExecutionLen, 2000);
        hal_.write32(kOffsetResetRtl, 1);
        hal_.write32(kOffsetResetRtl, 0);

        utils::Time::delayMs(50);
        return isIdle();
    }
};

#endif // ZYNQ_FAULT_TEST_SEM_DEVICE_HPP
