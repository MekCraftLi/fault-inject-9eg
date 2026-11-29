/**
 *******************************************************************************
 * @file    sem-types.hpp
 * @brief   UltraScale+ SEM 数据语义与强类型定义 (XCZU9EG 适配版)
 *******************************************************************************
 * @author  MekLi
 * @date    2026/11/17
 * @version 2.0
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
 * @brief UltraScale+ SEM 命令操作码 (PG187 Table 27)
 * ia_upper[7:4] 即为命令字
 */
enum class SemCmd : uint8_t {
    Idle        = 0xE0, // 4'b1110: 进入空闲模式 (PG187 Directed State Change to Idle)
    InjectErr   = 0xC0, // 4'b1100: 注入错误 (PG187 'N' Command 44-bit LFA XOR 翻转)
    Observation = 0xA0, // 4'b1010: 进入观察模式
    Reset       = 0xB0, // 4'b1011: 复位 SEM
};

inline SemState parseSemState(uint32_t rawVal) {
    // 对应 bram_ctrl 中 { status_observation, status_injection, status_initialization, command_busy }
    bool busy = (rawVal & (1 << 0)) != 0;
    bool init = (rawVal & (1 << 1)) != 0;
    bool inj  = (rawVal & (1 << 2)) != 0;
    bool obs  = (rawVal & (1 << 3)) != 0;

    if (init) return SemState::Uninitialized;
    if (inj)  return SemState::Injection;
    if (obs)  return SemState::Observation;
    if (busy) return SemState::Busy;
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

#endif // ZYNQ_FAULT_TEST_SEM_TYPES_HPP
