`timescale 1 ps / 1 ps

/**
 * @brief 故障注入顶层编排状态机 (Orchestrator FSM)
 *        1. 等待 SEM 初始化完成并自动发 0xE0 切入 IDLE；
 *        2. 响应 PS 两相翻转请求 (i_ps_req_toggle != o_pl_ack_toggle):
 *           - 8'h51 ('Q'): 单次配置帧回读，返回目标字/位；
 *           - 8'hC0      : 注前 Q 读 -> N 注错 -> 注后 Q 校验 (失败自增重试，超过10次报错上报；
 *                          翻转成功后同步运行 DUT 与 Golden，均完成后上报结果与失败次数)；
 *           - 8'hC1      : 恢复注错闭环 (同 8'hC0 重试校验翻转，完成后直接上报 PS 不跑 DUT)；
 *           - 8'hA0/8'hE0: 切换 Observation / Idle 模式。
 */
module fault_inj_fsm #(
    parameter [3:0] MAX_FAIL_LIMIT = 4'd10  // 允许最大失败次数 (超过 10 次即第 11 次失败时中止上报)
) (
    input wire clk,
    input wire rst,        // 硬件主复位 (仅接 pl_rst[0])
    input wire i_soft_rst, // PS 软复位 (复位控制状态机，但保留 SEM 已完成初始化历史)

    // SEM 原始状态输入
    input wire i_sem_init,
    input wire i_sem_obs,
    input wire i_sem_inj,
    input wire i_sem_busy,

    // PS <-> PL 交互接口 (接 bram_ctrl)
    input  wire        i_ps_req_toggle,
    input  wire [ 7:0] i_ps_opcode,
    input  wire [31:0] i_ps_lfa,
    output reg         o_sem_init_done,
    output reg  [ 3:0] o_sem_fsm_state,
    output reg         o_pl_ack_toggle,
    output reg  [ 2:0] o_err_code,       // 0=OK, 1=CMD超时, 2=Q回读超时, 3=翻转失败超10次, 4=非法指令, 5=DUT超时
    output reg  [31:0] o_pre_word,
    output reg  [31:0] o_post_word,
    output reg         o_pre_bit,
    output reg         o_post_bit,
    output reg  [ 3:0] o_fail_count,     // 翻转失败次数 (0..11)
    output reg  [31:0] o_dut_result,
    output reg  [31:0] o_golden_result,
    output reg         o_dut_mismatch,

    // 对接 sem_cmd_ctrl (并行命令接口)
    output reg         o_cmd_req_toggle,
    output reg  [ 7:0] o_cmd_opcode,
    output reg  [31:0] o_cmd_lfa,
    input  wire        i_cmd_ack_toggle,
    input  wire        i_cmd_timeout,

    // 对接 sem_query_ctrl (Monitor Q 回读接口)
    output reg         o_qry_req_toggle,
    output reg  [31:0] o_qry_lfa,
    input  wire        i_qry_ack_toggle,
    input  wire [31:0] i_qry_word_data,
    input  wire        i_qry_bit_val,
    input  wire        i_qry_timeout,

    // 对接 dut_runner (DUT 与 Golden 并行运行控制器)
    output reg         o_dut_req_toggle,
    input  wire        i_dut_ack_toggle,
    input  wire [31:0] i_dut_result,
    input  wire [31:0] i_golden_result,
    input  wire        i_dut_mismatch,
    input  wire        i_dut_timeout
);

    localparam ERR_NONE        = 3'd0;
    localparam ERR_CMD_TIMEOUT = 3'd1;
    localparam ERR_QRY_TIMEOUT = 3'd2;
    localparam ERR_NO_FLIP     = 3'd3;
    localparam ERR_BAD_OPCODE  = 3'd4;
    localparam ERR_DUT_TIMEOUT = 3'd5;

    localparam S_WAIT_INIT     = 4'd0;
    localparam S_INIT_DONE     = 4'd1;
    localparam S_WAIT_SEM_IDLE = 4'd2;
    localparam S_READY_IDLE    = 4'd3;
    localparam S_PRE_READ      = 4'd4;
    localparam S_INJECT_CMD    = 4'd5;
    localparam S_POST_READ     = 4'd6;
    localparam S_QRY_ONLY      = 4'd7;
    localparam S_MODE_CMD      = 4'd8;
    localparam S_RUN_DUT       = 4'd9;
    localparam S_SEM_ERR       = 4'd15;

    reg sem_init_d1;
    reg sem_hw_initialized;

    wire init_fall_edge = (sem_init_d1 == 1'b1) && (i_sem_init == 1'b0);

    always @(posedge clk) begin
        if (rst) begin
            sem_init_d1        <= 1'b0;
            sem_hw_initialized <= 1'b0;
        end else begin
            sem_init_d1 <= i_sem_init;
            if (i_sem_init) begin
                sem_hw_initialized <= 1'b0;
            end else if (init_fall_edge || (!i_sem_init && i_sem_obs)) begin
                sem_hw_initialized <= 1'b1;
            end
        end
    end
    wire sem_cmd_done   = (o_cmd_req_toggle == i_cmd_ack_toggle);
    wire sem_qry_done   = (o_qry_req_toggle == i_qry_ack_toggle);
    wire dut_run_done   = (o_dut_req_toggle == i_dut_ack_toggle);
    wire ps_has_new_req = (i_ps_req_toggle != o_pl_ack_toggle);

    reg [31:0] lfa_latched;
    reg [ 7:0] opcode_latched;
    reg [ 3:0] fail_cnt;

    always @(posedge clk) begin
        if (rst || i_soft_rst) begin
            o_sem_init_done  <= 1'b0;
            o_sem_fsm_state  <= S_WAIT_INIT;
            o_pl_ack_toggle  <= 1'b0;
            o_err_code       <= ERR_NONE;
            o_pre_word       <= 32'd0;
            o_post_word      <= 32'd0;
            o_pre_bit        <= 1'b0;
            o_post_bit       <= 1'b0;
            o_fail_count     <= 4'd0;
            o_dut_result     <= 32'd0;
            o_golden_result  <= 32'd0;
            o_dut_mismatch   <= 1'b0;
            o_cmd_req_toggle <= 1'b0;
            o_cmd_opcode     <= 8'd0;
            o_cmd_lfa        <= 32'd0;
            o_qry_req_toggle <= 1'b0;
            o_qry_lfa        <= 32'd0;
            o_dut_req_toggle <= 1'b0;
            lfa_latched      <= 32'd0;
            opcode_latched   <= 8'd0;
            fail_cnt         <= 4'd0;
        end else begin
            case (o_sem_fsm_state)
                S_WAIT_INIT: begin
                    if (init_fall_edge || (!i_sem_init && i_sem_obs)) begin
                        o_sem_fsm_state <= S_INIT_DONE;
                    end else if (sem_hw_initialized && !i_sem_init && !i_sem_obs && !i_sem_inj && !i_sem_busy) begin
                        // 软复位恢复场景：SEM 在硬件层面早已完成初始化且当前正处于 IDLE
                        o_sem_init_done <= 1'b1;
                        o_sem_fsm_state <= S_READY_IDLE;
                    end
                end

                S_INIT_DONE: begin
                    if (i_sem_obs && sem_cmd_done) begin
                        o_cmd_opcode     <= 8'hE0;
                        o_cmd_lfa        <= 32'd0;
                        o_cmd_req_toggle <= ~o_cmd_req_toggle;
                        o_sem_fsm_state  <= S_WAIT_SEM_IDLE;
                    end
                end

                S_WAIT_SEM_IDLE: begin
                    if (sem_cmd_done) begin
                        if (i_cmd_timeout) begin
                            o_err_code      <= ERR_CMD_TIMEOUT;
                            o_sem_fsm_state <= S_SEM_ERR;
                        end else begin
                            o_sem_init_done <= 1'b1;
                            o_sem_fsm_state <= S_READY_IDLE;
                        end
                    end
                end

                S_READY_IDLE: begin
                    if (ps_has_new_req && sem_cmd_done && sem_qry_done && dut_run_done) begin
                        lfa_latched    <= i_ps_lfa;
                        opcode_latched <= i_ps_opcode;
                        fail_cnt       <= 4'd0;
                        o_fail_count   <= 4'd0;
                        o_err_code     <= ERR_NONE;

                        case (i_ps_opcode)
                            8'h51: begin // 'Q': 仅回读目标帧字与目标位
                                o_qry_lfa        <= i_ps_lfa;
                                o_qry_req_toggle <= ~o_qry_req_toggle;
                                o_sem_fsm_state  <= S_QRY_ONLY;
                            end
                            8'hC0, 8'hC1: begin // 注错/恢复闭环: 注前 Q 读 -> N 注错(失败重试) -> 跑 DUT/Golden(仅0xC0)
                                o_qry_lfa        <= i_ps_lfa;
                                o_qry_req_toggle <= ~o_qry_req_toggle;
                                o_sem_fsm_state  <= S_PRE_READ;
                            end
                            8'hD0: begin // 仅执行 DUT 与 Golden 对比 (不注错，用于基线校验与恢复后完整性检查)
                                o_dut_req_toggle <= ~o_dut_req_toggle;
                                o_sem_fsm_state  <= S_RUN_DUT;
                            end
                            8'hA0, 8'hE0: begin // 切 Observation / Idle 模式
                                o_cmd_opcode     <= i_ps_opcode;
                                o_cmd_lfa        <= 32'd0;
                                o_cmd_req_toggle <= ~o_cmd_req_toggle;
                                o_sem_fsm_state  <= S_MODE_CMD;
                            end
                            default: begin
                                o_err_code      <= ERR_BAD_OPCODE;
                                o_pl_ack_toggle <= i_ps_req_toggle;
                            end
                        endcase
                    end
                end

                S_QRY_ONLY: begin
                    if (sem_qry_done) begin
                        o_pre_word <= i_qry_word_data;
                        o_pre_bit  <= i_qry_bit_val;
                        if (i_qry_timeout) begin
                            o_err_code <= ERR_QRY_TIMEOUT;
                        end
                        o_pl_ack_toggle <= i_ps_req_toggle;
                        o_sem_fsm_state <= S_READY_IDLE;
                    end
                end

                S_PRE_READ: begin
                    if (sem_qry_done) begin
                        o_pre_word <= i_qry_word_data;
                        o_pre_bit  <= i_qry_bit_val;
                        if (i_qry_timeout) begin
                            o_err_code      <= ERR_QRY_TIMEOUT;
                            o_pl_ack_toggle <= i_ps_req_toggle;
                            o_sem_fsm_state <= S_READY_IDLE;
                        end else begin
                            o_cmd_opcode     <= 8'hC0; // 物理注入命令字均为 0xC0
                            o_cmd_lfa        <= lfa_latched;
                            o_cmd_req_toggle <= ~o_cmd_req_toggle;
                            o_sem_fsm_state  <= S_INJECT_CMD;
                        end
                    end
                end

                S_INJECT_CMD: begin
                    if (sem_cmd_done) begin
                        if (i_cmd_timeout) begin
                            o_err_code      <= ERR_CMD_TIMEOUT;
                            o_fail_count    <= fail_cnt;
                            o_pl_ack_toggle <= i_ps_req_toggle;
                            o_sem_fsm_state <= S_READY_IDLE;
                        end else begin
                            o_qry_lfa        <= lfa_latched;
                            o_qry_req_toggle <= ~o_qry_req_toggle;
                            o_sem_fsm_state  <= S_POST_READ;
                        end
                    end
                end

                S_POST_READ: begin
                    if (sem_qry_done) begin
                        o_post_word <= i_qry_word_data;
                        o_post_bit  <= i_qry_bit_val;
                        if (i_qry_timeout) begin
                            o_err_code      <= ERR_QRY_TIMEOUT;
                            o_fail_count    <= fail_cnt;
                            o_pl_ack_toggle <= i_ps_req_toggle;
                            o_sem_fsm_state <= S_READY_IDLE;
                        end else if (i_qry_bit_val != o_pre_bit) begin
                            // 比特成功翻转！记录此前累计失败次数
                            o_fail_count <= fail_cnt;
                            if (opcode_latched == 8'hC0) begin
                                // 启动 DUT 与 Golden 并行计算
                                o_dut_req_toggle <= ~o_dut_req_toggle;
                                o_sem_fsm_state  <= S_RUN_DUT;
                            end else begin
                                // 8'hC1 仅恢复校验，不跑 DUT
                                o_err_code      <= ERR_NONE;
                                o_pl_ack_toggle <= i_ps_req_toggle;
                                o_sem_fsm_state <= S_READY_IDLE;
                            end
                        end else begin
                            // 未成功翻转：失败计数器自增
                            if (fail_cnt >= MAX_FAIL_LIMIT) begin
                                // 失败次数已超过 10 次 (fail_cnt + 1 == 11)，中止并上报 PS
                                o_fail_count    <= fail_cnt + 4'd1;
                                o_err_code      <= ERR_NO_FLIP;
                                o_pl_ack_toggle <= i_ps_req_toggle;
                                o_sem_fsm_state <= S_READY_IDLE;
                            end else begin
                                fail_cnt         <= fail_cnt + 4'd1;
                                o_cmd_opcode     <= 8'hC0;
                                o_cmd_lfa        <= lfa_latched;
                                o_cmd_req_toggle <= ~o_cmd_req_toggle;
                                o_sem_fsm_state  <= S_INJECT_CMD;
                            end
                        end
                    end
                end

                S_RUN_DUT: begin
                    if (dut_run_done) begin
                        o_dut_result    <= i_dut_result;
                        o_golden_result <= i_golden_result;
                        o_dut_mismatch  <= i_dut_mismatch;
                        o_err_code      <= i_dut_timeout ? ERR_DUT_TIMEOUT : ERR_NONE;
                        o_pl_ack_toggle <= i_ps_req_toggle;
                        o_sem_fsm_state <= S_READY_IDLE;
                    end
                end

                S_MODE_CMD: begin
                    if (sem_cmd_done) begin
                        if (i_cmd_timeout) begin
                            o_err_code <= ERR_CMD_TIMEOUT;
                        end
                        o_pl_ack_toggle <= i_ps_req_toggle;
                        o_sem_fsm_state <= S_READY_IDLE;
                    end
                end

                S_SEM_ERR: begin
                    o_sem_fsm_state <= S_SEM_ERR;
                end

                default: begin
                    o_sem_init_done  <= 1'b0;
                    o_sem_fsm_state  <= S_WAIT_INIT;
                    o_cmd_req_toggle <= 1'b0;
                    o_qry_req_toggle <= 1'b0;
                    o_dut_req_toggle <= 1'b0;
                end
            endcase
        end
    end

endmodule
