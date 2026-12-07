/**
 *******************************************************************************
 * @file    sem-types.hpp
 * @brief   UltraScale+ SEM 数据语义与强类型定义 (XCZU9EG fault-9eg HW-FSM 适配版)
 *******************************************************************************
 * @author  MekLi
 * @date    2026/11/29
 * @version 3.0
 *******************************************************************************
 */

#ifndef ZYNQ_FAULT_TEST_SEM_TYPES_HPP
#define ZYNQ_FAULT_TEST_SEM_TYPES_HPP

#include <stdint.h>

enum class SemState : uint8_t {
    Uninitialized = 0,
    Observation   = 1,
    Injection     = 2,
    Idle          = 3,
    Busy          = 4,
    Invalid       = 0xFF,
};

enum class InjectionResult : uint8_t {
    Success   = 0,
    Busy      = 1,
    Timeout   = 2,
    Triggered = 3,
};

/**
 * @brief PL 状态机 (bram_ctrl 0x0010) 状态编码，对应 fault_inj_fsm.v
 */
enum class PlFsmState : uint8_t {
    WaitInit     = 0,
    InitDone     = 1,
    WaitSemIdle  = 2,
    ReadyIdle    = 3,
    PreRead      = 4,
    InjectCmd    = 5,
    PostRead     = 6,
    QryOnly      = 7,
    ModeCmd      = 8,
    RunDut       = 9,
    SemErr       = 15,
};

/**
 * @brief PL 状态机错误码 (bram_ctrl 0x0014 bits[3:1])
 */
enum class PlErrCode : uint8_t {
    None        = 0,
    CmdTimeout  = 1,
    QryTimeout  = 2,
    NoFlip      = 3,
    BadOpcode   = 4,
    DutTimeout  = 5,
    PsTimeout   = 6, // PS 侧轮询超时或软复位兜底
};

/**
 * @brief UltraScale+ SEM / PL 状态机命令操作码 (bram_ctrl 0x0004)
 */
enum class SemCmd : uint8_t {
    Query       = 0x51, // 'Q': 仅触发 Monitor Q 读帧并锁存 preWord/preBit
    Observation = 0xA0, // 切换至 Observation 观察模式
    InjectErr   = 0xC0, // 注错闭环: Pre-Q -> N 注错(失败重试) -> Post-Q -> 运行 DUT & Golden
    InjectRun   = 0xC0, // InjectErr 别名
    Recover     = 0xC1, // 恢复闭环: Pre-Q -> N 翻转恢复(失败重试) -> Post-Q (不跑 DUT)
    RunOnly     = 0xD0, // 仅运行 DUT & Golden (无注错，用于黄金基线与恢复后完整性自检)
    Idle        = 0xE0, // 切换至 Idle 空闲模式
};

/**
 * @brief 单次 PL 握手事务的完整返回快照
 */
struct PlTxnResult {
    bool      ok{false};
    bool      timedOut{false};
    PlErrCode errCode{PlErrCode::None};
    uint8_t   failCount{0};
    uint8_t   preBit{0};
    uint8_t   postBit{0};
    uint32_t  preWord{0};
    uint32_t  postWord{0};
    uint32_t  dutResult{0};
    uint32_t  goldenResult{0};
    bool      dutMismatch{false};
    uint32_t  durationUs{0};
    PlFsmState fsmState{PlFsmState::WaitInit};
};

/**
 * @brief 解析 bram_ctrl 0x0008 状态字:
 *        {27'b0, sem_status_init[4], sem_status_obs[3], sem_status_inj[2], sem_status_cls[1], sem_init_done[0]}
 */
inline SemState parseSemState(uint32_t rawVal) {
    bool initDone = (rawVal & (1U << 0)) != 0;
    bool cls      = (rawVal & (1U << 1)) != 0;
    bool inj      = (rawVal & (1U << 2)) != 0;
    bool obs      = (rawVal & (1U << 3)) != 0;
    bool init     = (rawVal & (1U << 4)) != 0;

    if (init || !initDone) return SemState::Uninitialized;
    if (inj)               return SemState::Injection;
    if (obs)               return SemState::Observation;
    if (cls)               return SemState::Busy;
    return SemState::Idle;
}

inline const char* toString(SemState state) {
    switch (state) {
        case SemState::Uninitialized: return "Uninitialized";
        case SemState::Observation:   return "Observation";
        case SemState::Injection:     return "Injection";
        case SemState::Idle:          return "Idle";
        case SemState::Busy:          return "Busy";
        default:                      return "Invalid";
    }
}

inline const char* toString(PlErrCode err) {
    switch (err) {
        case PlErrCode::None:       return "OK";
        case PlErrCode::CmdTimeout: return "CMD_TO";
        case PlErrCode::QryTimeout: return "QRY_TO";
        case PlErrCode::NoFlip:     return "NO_FLIP";
        case PlErrCode::BadOpcode:  return "BAD_OP";
        case PlErrCode::DutTimeout: return "DUT_TO";
        case PlErrCode::PsTimeout:  return "PS_TO";
        default:                    return "UNKNOWN";
    }
}

#endif // ZYNQ_FAULT_TEST_SEM_TYPES_HPP
