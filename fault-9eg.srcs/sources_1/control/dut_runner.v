`timescale 1 ps / 1 ps

/**
 * @brief DUT 与 Golden 并行隔离运行控制器
 *        1. 收到两相翻转请求后，同时对 dut_inst / golden_inst 及各自 FIM 发出复位脉冲；
 *        2. 使能双方同时运行，分别等待 i_dut_done 与 i_golden_done；
 *        3. 双方均完成后锁存各自输出并给出 mismatch 标志；若超时则报 o_timeout。
 */
module dut_runner #(
    parameter integer TIMEOUT_CYCLES = 32'd1_000_000  // 默认 10ms @ 100MHz
) (
    input wire clk,
    input wire rst,

    // 与 fault_inj_fsm 的两相翻转握手接口
    input  wire        i_req_toggle,
    input  wire [31:0] i_exec_cycles,
    output reg         o_ack_toggle,
    output reg  [31:0] o_dut_result,
    output reg  [31:0] o_golden_result,
    output reg         o_mismatch,
    output reg         o_timeout,

    // 控制各自 FIM 与待测/黄金算法模块
    output reg         o_run_rst_n,
    output reg         o_run_clk_en,
    output reg  [31:0] o_eff_cycles,
    input  wire        i_dut_done,
    input  wire        i_golden_done,
    input  wire        i_extra_mismatch,
    input  wire [31:0] i_dut_raw_res,
    input  wire [31:0] i_golden_raw_res
);

    localparam R_IDLE  = 3'd0;
    localparam R_RESET = 3'd1;
    localparam R_START = 3'd2;
    localparam R_RUN   = 3'd3;
    localparam R_DONE  = 3'd4;

    reg [ 2:0] state;
    reg [ 1:0] rst_cnt;
    reg        dut_done_seen;
    reg        golden_done_seen;
    reg [31:0] dut_res_latch;
    reg [31:0] golden_res_latch;
    reg [31:0] timeout_cnt;

    wire has_new_req = (i_req_toggle != o_ack_toggle);

    // 实时捕捉任意一侧的完成标志，兼容同时或先后拉高
    wire dut_done_now    = dut_done_seen    || i_dut_done;
    wire golden_done_now = golden_done_seen || i_golden_done;

    always @(posedge clk) begin
        if (rst) begin
            state            <= R_IDLE;
            rst_cnt          <= 2'd0;
            dut_done_seen    <= 1'b0;
            golden_done_seen <= 1'b0;
            dut_res_latch    <= 32'd0;
            golden_res_latch <= 32'd0;
            timeout_cnt      <= 32'd0;
            o_ack_toggle     <= 1'b0;
            o_dut_result     <= 32'd0;
            o_golden_result  <= 32'd0;
            o_mismatch       <= 1'b0;
            o_timeout        <= 1'b0;
            o_run_rst_n      <= 1'b1;
            o_run_clk_en     <= 1'b0;
            o_eff_cycles     <= 32'd10;
        end else begin
            case (state)
                R_IDLE: begin
                    o_run_rst_n  <= 1'b1;
                    o_run_clk_en <= 1'b0;
                    timeout_cnt  <= 32'd0;
                    if (has_new_req) begin
                        o_eff_cycles     <= (i_exec_cycles == 32'd0) ? 32'd136 : i_exec_cycles;
                        dut_done_seen    <= 1'b0;
                        golden_done_seen <= 1'b0;
                        dut_res_latch    <= 32'd0;
                        golden_res_latch <= 32'd0;
                        o_timeout        <= 1'b0;
                        o_run_rst_n      <= 1'b0; // 同步拉低复位，清零 FIM 计数器和 DUT/Golden 状态
                        rst_cnt          <= 2'd0;
                        state            <= R_RESET;
                    end
                end

                R_RESET: begin
                    o_run_rst_n <= 1'b0;
                    if (rst_cnt == 2'd2) begin
                        o_run_rst_n <= 1'b1; // 释放复位
                        state       <= R_START;
                    end else begin
                        rst_cnt <= rst_cnt + 2'd1;
                    end
                end

                R_START: begin
                    o_run_clk_en <= 1'b1; // 同时使能 DUT 和 Golden 时钟
                    timeout_cnt  <= 32'd0;
                    state        <= R_RUN;
                end

                R_RUN: begin
                    if (i_dut_done && !dut_done_seen) begin
                        dut_done_seen <= 1'b1;
                        dut_res_latch <= i_dut_raw_res;
                    end
                    if (i_golden_done && !golden_done_seen) begin
                        golden_done_seen <= 1'b1;
                        golden_res_latch <= i_golden_raw_res;
                    end

                    if (dut_done_now && golden_done_now) begin
                        o_run_clk_en    <= 1'b0;
                        o_dut_result    <= dut_done_seen    ? dut_res_latch    : i_dut_raw_res;
                        o_golden_result <= golden_done_seen ? golden_res_latch : i_golden_raw_res;
                        state           <= R_DONE;
                    end else if (timeout_cnt >= TIMEOUT_CYCLES) begin
                        o_run_clk_en    <= 1'b0;
                        o_dut_result    <= dut_done_seen    ? dut_res_latch    : i_dut_raw_res;
                        o_golden_result <= golden_done_seen ? golden_res_latch : i_golden_raw_res;
                        o_timeout       <= 1'b1;
                        state           <= R_DONE;
                    end else begin
                        timeout_cnt <= timeout_cnt + 32'd1;
                    end
                end

                R_DONE: begin
                    o_mismatch   <= (o_dut_result != o_golden_result) | i_extra_mismatch;
                    o_ack_toggle <= i_req_toggle;
                    state        <= R_IDLE;
                end

                default: begin
                    state        <= R_IDLE;
                    o_run_rst_n  <= 1'b1;
                    o_run_clk_en <= 1'b0;
                end
            endcase
        end
    end

endmodule
