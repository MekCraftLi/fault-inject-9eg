/**
 *******************************************************************************
 * @file    table_far_policy.hpp
 * @brief   基于预定义配置字典的查表注错策略 (PBlock Target Table Policy)
 *******************************************************************************
 * @author  MekLi
 * @date    2026/11/17
 * @version 1.0
 *******************************************************************************
 */

#ifndef ZYNQ_FAULT_TEST_TABLE_FAR_POLICY_HPP
#define ZYNQ_FAULT_TEST_TABLE_FAR_POLICY_HPP

#include "test/ifar_policy.hpp"
#include "application/ebd_table.h"

class TableFarPolicy : public IFarPolicy {
private:
    const PBlockTarget* targets_{nullptr};
    size_t count_{0};
    size_t index_{0};

public:
    TableFarPolicy(const PBlockTarget* targets, size_t count)
        : targets_(targets), count_(count), index_(0) {}

    bool hasNext() const override {
        return index_ < count_;
    }

    FaultAddress nextAddress() override {
        if (index_ < count_) {
            const auto& t = targets_[index_++];
            uint16_t bitOffset = static_cast<uint16_t>(t.word * 32 + t.bit);
            return FaultAddress(t.far, bitOffset, t.frame);
        }
        return FaultAddress(0, 0, 0);
    }

    size_t totalCount() const override {
        return count_;
    }

    void reset() override {
        index_ = 0;
    }
};

#endif // ZYNQ_FAULT_TEST_TABLE_FAR_POLICY_HPP
