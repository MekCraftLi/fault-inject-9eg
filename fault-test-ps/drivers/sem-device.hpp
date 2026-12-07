/**
 *******************************************************************************
 * @file    sem-device.hpp
 * @brief   SEM + fault_inj_fsm 两相握手控制器驱动 (XCZU9EG bram_ctrl 0x00..0x38 适配版)
 *******************************************************************************
 * @author  MekLi
 * @date    2026/11/29
 * @version 4.0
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

    // 对齐 fault-9eg/bram_ctrl.v 寄存器物理偏移 (字节寻址)
    static constexpr uint32_t kOffsetSemAddr      = 0x00; // RW: SEM_COMMAND_ADDR (32-bit LFA)
    static constexpr uint32_t kOffsetSemOpcode    = 0x04; // RW: SEM_COMMAND_TYPE ([7:0] opcode)
    static constexpr uint32_t kOffsetSemStatus    = 0x08; // RO: {init[4], obs[3], inj[2], cls[1], sem_init_done[0]}
    static constexpr uint32_t kOffsetReqToggle    = 0x0C; // RW: PS_REG_TOGGLE ([0] 两相握手翻转触发)
    static constexpr uint32_t kOffsetFsmStatus    = 0x10; // RO: {28'b0, fsm_status[3:0]}
    static constexpr uint32_t kOffsetAckResult    = 0x14; // RO: {mismatch[10], fail_cnt[9:6], post_bit[5], pre_bit[4], err[3:1], ack[0]}
    static constexpr uint32_t kOffsetSoftReset    = 0x18; // RW: PS_SOFT_RESET ([0], 拉高同步清除 req_toggle)
    static constexpr uint32_t kOffsetPreWord      = 0x1C; // RO: qry_pre_word[31:0]
    static constexpr uint32_t kOffsetPostWord     = 0x20; // RO: qry_post_word[31:0]
    static constexpr uint32_t kOffsetDutParam1    = 0x24; // RW: DUT_PARAM1[31:0]
    static constexpr uint32_t kOffsetDutParam2    = 0x28; // RW: DUT_PARAM2[31:0]
    static constexpr uint32_t kOffsetDutExecCycles= 0x2C; // RW: DUT_EXEC_CYCLES[31:0]
    static constexpr uint32_t kOffsetDutResult    = 0x30; // RO: dut_result[31:0]
    static constexpr uint32_t kOffsetGoldenResult = 0x34; // RO: golden_result[31:0]
    static constexpr uint32_t kOffsetFailCount    = 0x38; // RO: {28'b0, fail_count[3:0]}

    PlTxnResult executeCmd(uint32_t lfa, SemCmd opcode, uint32_t timeoutMs,
                           bool setDutParams = false, uint32_t param1 = 0, uint32_t param2 = 0, uint32_t execCycles = 10) {
        PlTxnResult res{};
        utils::Stopwatch sw;

        // 1. 先检查并等待 PL 状态机处于 S_READY_IDLE，若处于异常或忙碌则超时后软复位恢复
        if (!waitForFsmReady(timeoutMs)) {
            res.timedOut = true;
            res.errCode  = PlErrCode::PsTimeout;
            res.fsmState = getFsmState();
            res.durationUs = static_cast<uint32_t>(sw.elapsedUs());
            softReset(1000);
            return res;
        }

        // 2. 写入参数寄存器
        hal_.write32(kOffsetSemAddr, lfa);
        hal_.write32(kOffsetSemOpcode, static_cast<uint32_t>(opcode));
        if (setDutParams) {
            hal_.write32(kOffsetDutParam1, param1);
            hal_.write32(kOffsetDutParam2, param2);
            hal_.write32(kOffsetDutExecCycles, execCycles);
        }

        // 3. 翻转 PS_REG_TOGGLE[0] 发起两相异步/跨模块握手
        uint32_t curReq    = hal_.read32(kOffsetReqToggle) & 0x1U;
        uint32_t targetAck = curReq ^ 0x1U;
        hal_.write32(kOffsetReqToggle, targetAck);

        // 4. 带确定性超时的应答轮询
        utils::Timeout deadline = utils::Timeout::fromMs(timeoutMs);
        uint32_t ackReg = 0;
        bool acked = false;
        while (!deadline.isExpired()) {
            ackReg = hal_.read32(kOffsetAckResult);
            if ((ackReg & 0x1U) == targetAck) {
                acked = true;
                break;
            }
            utils::Time::delayUs(5);
        }

        res.durationUs = static_cast<uint32_t>(sw.elapsedUs());
        res.fsmState   = getFsmState();

        if (!acked) {
            res.timedOut = true;
            res.errCode  = PlErrCode::PsTimeout;
            softReset(1000);
            return res;
        }

        // 5. 解析结果快照
        res.errCode      = static_cast<PlErrCode>((ackReg >> 1) & 0x7U);
        res.preBit       = static_cast<uint8_t>((ackReg >> 4) & 0x1U);
        res.postBit      = static_cast<uint8_t>((ackReg >> 5) & 0x1U);
        res.failCount    = static_cast<uint8_t>((ackReg >> 6) & 0xFU);
        res.dutMismatch  = ((ackReg >> 10) & 0x1U) != 0;
        res.preWord      = hal_.read32(kOffsetPreWord);
        res.postWord     = hal_.read32(kOffsetPostWord);
        res.dutResult    = hal_.read32(kOffsetDutResult);
        res.goldenResult = hal_.read32(kOffsetGoldenResult);
        res.ok           = (res.errCode == PlErrCode::None);
        return res;
    }

public:
    explicit SemDevice(ISemHal& hal) : hal_(hal) {}

    SemDevice(const SemDevice&) = delete;
    SemDevice& operator=(const SemDevice&) = delete;

    uint32_t readRawStatus() const { return hal_.read32(kOffsetSemStatus); }
    uint32_t readRawAckResult() const { return hal_.read32(kOffsetAckResult); }
    uint32_t readRawReqToggle() const { return hal_.read32(kOffsetReqToggle); }

    PlFsmState getFsmState() const {
        return static_cast<PlFsmState>(hal_.read32(kOffsetFsmStatus) & 0xFU);
    }

    SemState getSemState() const {
        return parseSemState(readRawStatus());
    }

    bool isInitDone() const {
        return (readRawStatus() & 0x1U) != 0;
    }

    bool isFsmReady() const {
        uint32_t ack = hal_.read32(kOffsetAckResult) & 0x1U;
        uint32_t req = hal_.read32(kOffsetReqToggle) & 0x1U;
        return isInitDone() && (getFsmState() == PlFsmState::ReadyIdle) && (ack == req);
    }

    bool isObservation() const { return (getSemState() == SemState::Observation); }
    bool isIdle()        const { return (getSemState() == SemState::Idle); }
    bool isReady()       const { return isFsmReady(); }

    bool waitForInitReady(uint32_t timeoutMs = 5000) const {
        utils::Timeout deadline = utils::Timeout::fromMs(timeoutMs);
        while (!deadline.isExpired()) {
            if (isFsmReady()) {
                return true;
            }
            utils::Time::delayUs(50);
        }
        return false;
    }

    bool waitForFsmReady(uint32_t timeoutMs = 1000) const {
        utils::Timeout deadline = utils::Timeout::fromMs(timeoutMs);
        while (!deadline.isExpired()) {
            if (isFsmReady()) {
                return true;
            }
            utils::Time::delayUs(10);
        }
        return false;
    }

    bool softReset(uint32_t timeoutMs = 2000) {
        hal_.write32(kOffsetSoftReset, 1U);
        utils::Time::delayUs(10);
        hal_.write32(kOffsetSoftReset, 0U);
        return waitForInitReady(timeoutMs);
    }

    bool enterIdle(uint32_t timeoutMs = 1000) {
        PlTxnResult r = executeCmd(0U, SemCmd::Idle, timeoutMs);
        return r.ok;
    }

    bool enterObservation(uint32_t timeoutMs = 1000) {
        PlTxnResult r = executeCmd(0U, SemCmd::Observation, timeoutMs);
        return r.ok;
    }

    PlTxnResult queryFrame(uint32_t lfa, uint32_t timeoutMs = 500) {
        return executeCmd(lfa, SemCmd::Query, timeoutMs);
    }

    PlTxnResult injectAndRun(uint32_t lfa, uint32_t param1, uint32_t param2,
                             uint32_t execCycles = 10, uint32_t timeoutMs = 2000) {
        return executeCmd(lfa, SemCmd::InjectErr, timeoutMs, true, param1, param2, execCycles);
    }

    PlTxnResult recoverBit(uint32_t lfa, uint32_t timeoutMs = 2000) {
        return executeCmd(lfa, SemCmd::Recover, timeoutMs);
    }

    PlTxnResult runBaselineOnly(uint32_t execCycles = 114, uint32_t timeoutMs = 2000) {
        return executeCmd(0U, SemCmd::RunOnly, timeoutMs, true, 0U, 0U, execCycles);
    }

    // 兼容旧版调用接口
    bool trigger(uint32_t lfaAddress, SemCmd cmd = SemCmd::InjectErr) {
        PlTxnResult r = executeCmd(lfaAddress, cmd, 2000, cmd == SemCmd::InjectErr, 0x12345678U, 0x87654321U, 10);
        return r.ok;
    }
};

#endif // ZYNQ_FAULT_TEST_SEM_DEVICE_HPP
