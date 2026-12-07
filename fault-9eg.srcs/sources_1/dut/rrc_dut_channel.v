`timescale 1 ns / 1 ps

/**
 * @brief 单通道 RRC 匹配滤波器激励馈送与有效输出采集端口
 *        - 运行在各自独立的门控时钟域 (dut_clk 或 golden_clk)；
 *        - 开启时钟后首 2 拍强制拉高 syncReset=1、validIn=0，确保 MATLAB 生成抽头寄存器无残留；
 *        - 随后连续馈送 sample_len 个输入样本 + flush_len 个零填充，并采集全部 validOut 样本。
 */
module rrc_stream_port (
    input  wire               clk,
    input  wire               rst_n,
    input  wire        [ 7:0] i_sample_len,
    input  wire        [ 7:0] i_flush_len,
    output reg         [ 6:0] o_stim_rd_idx,
    input  wire signed [15:0] i_stim_sample,

    output reg                o_rrc_sync_rst,
    output reg                o_rrc_valid_in,
    output reg  signed [15:0] o_rrc_data_in,
    input  wire               i_rrc_valid_out,
    input  wire signed [32:0] i_rrc_data_out,

    output reg                o_mem_we,
    output reg         [ 6:0] o_mem_waddr,
    output reg  signed [31:0] o_mem_wdata,
    output reg         [ 7:0] o_valid_out_cnt
);

    localparam P_RST0 = 2'd0;
    localparam P_RST1 = 2'd1;
    localparam P_FEED = 2'd2;
    localparam P_WAIT = 2'd3;

    reg [1:0] phase;
    reg [7:0] in_sent_cnt;

    wire [7:0] eff_sample_len = (i_sample_len == 8'd0 || i_sample_len > 8'd128) ? 8'd64 : i_sample_len;
    wire [8:0] total_feed_len = {1'b0, eff_sample_len} + {1'b0, i_flush_len};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            phase           <= P_RST0;
            in_sent_cnt     <= 8'd0;
            o_stim_rd_idx   <= 7'd0;
            o_rrc_sync_rst  <= 1'b1;
            o_rrc_valid_in  <= 1'b0;
            o_rrc_data_in   <= 16'sd0;
            o_mem_we        <= 1'b0;
            o_mem_waddr     <= 7'd0;
            o_mem_wdata     <= 32'sd0;
            o_valid_out_cnt <= 8'd0;
        end else begin
            // 1. 样本输入与首 2 拍同步复位控制
            case (phase)
                P_RST0: begin
                    o_rrc_sync_rst <= 1'b1;
                    o_rrc_valid_in <= 1'b0;
                    o_rrc_data_in  <= 16'sd0;
                    o_stim_rd_idx  <= 7'd0;
                    phase          <= P_RST1;
                end
                P_RST1: begin
                    // 下一拍退出 syncReset，提前锁存 sample[0]
                    o_rrc_sync_rst <= 1'b0;
                    o_rrc_valid_in <= 1'b1;
                    o_rrc_data_in  <= i_stim_sample;
                    o_stim_rd_idx  <= (eff_sample_len > 8'd1) ? 7'd1 : 7'd0;
                    in_sent_cnt    <= 8'd1;
                    phase          <= P_FEED;
                end
                P_FEED: begin
                    o_rrc_sync_rst <= 1'b0;
                    if ({1'b0, in_sent_cnt} < total_feed_len) begin
                        o_rrc_valid_in <= 1'b1;
                        o_rrc_data_in  <= (in_sent_cnt < eff_sample_len) ? i_stim_sample : 16'sd0;
                        if (in_sent_cnt + 8'd1 < eff_sample_len) begin
                            o_stim_rd_idx <= in_sent_cnt[6:0] + 7'd1;
                        end
                        in_sent_cnt <= in_sent_cnt + 8'd1;
                    end else begin
                        o_rrc_valid_in <= 1'b0;
                        o_rrc_data_in  <= 16'sd0;
                        phase          <= P_WAIT;
                    end
                end
                default: begin
                    o_rrc_sync_rst <= 1'b0;
                    o_rrc_valid_in <= 1'b0;
                    o_rrc_data_in  <= 16'sd0;
                end
            endcase

            // 2. 有效输出采样捕获 (算术右移 1 位: sfix33_En30 -> sfix32_En29)
            o_mem_we <= 1'b0;
            if (i_rrc_valid_out && (o_valid_out_cnt < 8'd128)) begin
                o_mem_we        <= 1'b1;
                o_mem_waddr     <= o_valid_out_cnt[6:0];
                o_mem_wdata     <= i_rrc_data_out[32:1];
                o_valid_out_cnt <= o_valid_out_cnt + 8'd1;
            end else if (i_rrc_valid_out) begin
                o_valid_out_cnt <= o_valid_out_cnt + 8'd1;
            end
        end
    end

endmodule

/**
 * @brief 双通道 RRC 匹配滤波器测试包装与多拍输出对比器 (置于硬 PBlock 隔离区之外)
 *        - 在 R_RUN 期间分别在 dut_clk / golden_clk 下收集双通道输出至独立 RAM；
 *        - 两路 fim 均停止后，在 pl_clk 下顺序扫描比对全部有效输出序列，输出精确失真与误码指标；
 *        - 支持 PS 通过 BRAM 直接读取完整 DUT / Golden 过滤波形进行 MATLAB 黄金对拍。
 */
module rrc_dut_channel (
    input  wire               pl_clk,
    input  wire               sys_rst,

    input  wire               i_algo_rst_n,
    input  wire               i_algo_clk_en,
    input  wire               i_dut_fin,
    input  wire               i_golden_fin,

    // 参数配置 (来自 bram_ctrl)
    input  wire        [ 7:0] i_sample_len,
    input  wire        [ 7:0] i_flush_len,
    input  wire        [ 7:0] i_sym_offset,
    input  wire        [ 7:0] i_sym_step,
    input  wire        [ 7:0] i_num_syms,

    // 激励存储器双读口 (由 bram_ctrl 提供，运行期只读不写)
    output wire        [ 6:0] o_dut_stim_idx,
    input  wire signed [15:0] i_dut_stim_sample,
    output wire        [ 6:0] o_gld_stim_idx,
    input  wire signed [15:0] i_gld_stim_sample,

    // 连接受测 dut_inst (处于 pblock_dut 内)
    input  wire               dut_clk,
    output wire               o_dut_sync_rst,
    output wire               o_dut_valid_in,
    output wire signed [15:0] o_dut_data_in,
    input  wire               i_dut_valid_out,
    input  wire signed [32:0] i_dut_data_out,

    // 连接黄金 golden_inst (处于 pblock_golden 内)
    input  wire               golden_clk,
    output wire               o_gld_sync_rst,
    output wire               o_gld_valid_in,
    output wire signed [15:0] o_gld_data_in,
    input  wire               i_gld_valid_out,
    input  wire signed [32:0] i_gld_data_out,

    // 输出至 dut_runner 与 bram_ctrl 的比对摘要
    output reg                o_cmp_done,
    output reg                o_any_mismatch,
    output reg         [31:0] o_dut_rep_word,
    output reg         [31:0] o_gld_rep_word,
    output reg         [15:0] o_mismatch_cnt,
    output reg         [15:0] o_first_err_idx,
    output reg         [ 7:0] o_dut_valid_cnt,
    output reg         [ 7:0] o_gld_valid_cnt,
    output reg         [31:0] o_max_abs_err,
    output reg         [15:0] o_sym_err_cnt,

    // PS BRAM 回读波形窗口 (与 bram_ctrl 共同构成标准 1 拍同步读延迟)
    input  wire        [ 6:0] i_ps_out_rd_addr,
    output wire signed [31:0] o_ps_dut_out_rdata,
    output wire signed [31:0] o_ps_gld_out_rdata
);

    wire               dut_mem_we;
    wire        [ 6:0] dut_mem_waddr;
    wire signed [31:0] dut_mem_wdata;
    wire        [ 7:0] dut_valid_cnt_w;

    wire               gld_mem_we;
    wire        [ 6:0] gld_mem_waddr;
    wire signed [31:0] gld_mem_wdata;
    wire        [ 7:0] gld_valid_cnt_w;

    rrc_stream_port u_dut_port (
        .clk            (dut_clk),
        .rst_n          (i_algo_rst_n),
        .i_sample_len   (i_sample_len),
        .i_flush_len    (i_flush_len),
        .o_stim_rd_idx  (o_dut_stim_idx),
        .i_stim_sample  (i_dut_stim_sample),
        .o_rrc_sync_rst (o_dut_sync_rst),
        .o_rrc_valid_in (o_dut_valid_in),
        .o_rrc_data_in  (o_dut_data_in),
        .i_rrc_valid_out(i_dut_valid_out),
        .i_rrc_data_out (i_dut_data_out),
        .o_mem_we       (dut_mem_we),
        .o_mem_waddr    (dut_mem_waddr),
        .o_mem_wdata    (dut_mem_wdata),
        .o_valid_out_cnt(dut_valid_cnt_w)
    );

    rrc_stream_port u_gld_port (
        .clk            (golden_clk),
        .rst_n          (i_algo_rst_n),
        .i_sample_len   (i_sample_len),
        .i_flush_len    (i_flush_len),
        .o_stim_rd_idx  (o_gld_stim_idx),
        .i_stim_sample  (i_gld_stim_sample),
        .o_rrc_sync_rst (o_gld_sync_rst),
        .o_rrc_valid_in (o_gld_valid_in),
        .o_rrc_data_in  (o_gld_data_in),
        .i_rrc_valid_out(i_gld_valid_out),
        .i_rrc_data_out (i_gld_data_out),
        .o_mem_we       (gld_mem_we),
        .o_mem_waddr    (gld_mem_waddr),
        .o_mem_wdata    (gld_mem_wdata),
        .o_valid_out_cnt(gld_valid_cnt_w)
    );

    // 简单双口 RAM 存放每轮有效输出序列 (不带复位循环，由 Vivado 综合为紧凑 BRAM/LUTRAM)
    (* ram_style = "distributed" *) reg signed [31:0] dut_out_mem [0:127];
    (* ram_style = "distributed" *) reg signed [31:0] gld_out_mem [0:127];

    always @(posedge dut_clk) begin
        if (dut_mem_we) begin
            dut_out_mem[dut_mem_waddr] <= dut_mem_wdata;
        end
    end

    always @(posedge golden_clk) begin
        if (gld_mem_we) begin
            gld_out_mem[gld_mem_waddr] <= gld_mem_wdata;
        end
    end

    // pl_clk 域比对状态机与 PS 同步读复用 (单写单读真双口 RAM)
    localparam C_IDLE = 2'd0;
    localparam C_READ = 2'd1;
    localparam C_ACC  = 2'd2;
    localparam C_DONE = 2'd3;

    reg [ 1:0] cmp_state;
    reg [ 7:0] cmp_idx;
    reg [ 7:0] cmp_limit;
    reg        first_err_found;
    reg [ 7:0] next_sym_idx;
    reg [ 7:0] sym_checked;
    reg [31:0] peak_dut_val;
    reg [31:0] peak_gld_val;
    reg        peak_captured;
    reg signed [31:0] cmp_dut_rdata;
    reg signed [31:0] cmp_gld_rdata;

    wire       cmp_busy  = (cmp_state == C_READ) || (cmp_state == C_ACC);
    wire [6:0] ram_raddr = cmp_busy ? cmp_idx[6:0] : i_ps_out_rd_addr;

    always @(posedge pl_clk) begin
        cmp_dut_rdata <= dut_out_mem[ram_raddr];
        cmp_gld_rdata <= gld_out_mem[ram_raddr];
    end

    assign o_ps_dut_out_rdata = cmp_dut_rdata;
    assign o_ps_gld_out_rdata = cmp_gld_rdata;

    wire [7:0] eff_sym_offset = i_sym_offset;
    wire [7:0] eff_sym_step   = (i_sym_step == 8'd0) ? 8'd4 : i_sym_step;
    wire [7:0] eff_num_syms   = i_num_syms;

    wire signed [31:0] cur_dut_s = (cmp_idx < o_dut_valid_cnt) ? cmp_dut_rdata : 32'sd0;
    wire signed [31:0] cur_gld_s = (cmp_idx < o_gld_valid_cnt) ? cmp_gld_rdata : 32'sd0;
    wire signed [32:0] cur_diff  = {cur_dut_s[31], cur_dut_s} - {cur_gld_s[31], cur_gld_s};
    wire        [32:0] cur_abs   = cur_diff[32] ? (-cur_diff) : cur_diff;
    wire        [31:0] cur_abs32 = (cur_abs[32]) ? 32'hFFFF_FFFF : cur_abs[31:0];

    always @(posedge pl_clk) begin
        if (sys_rst) begin
            cmp_state       <= C_IDLE;
            cmp_idx         <= 8'd0;
            cmp_limit       <= 8'd0;
            first_err_found <= 1'b0;
            next_sym_idx    <= 8'd0;
            sym_checked     <= 8'd0;
            peak_dut_val    <= 32'd0;
            peak_gld_val    <= 32'd0;
            peak_captured   <= 1'b0;
            o_cmp_done      <= 1'b0;
            o_any_mismatch  <= 1'b0;
            o_dut_rep_word  <= 32'd0;
            o_gld_rep_word  <= 32'd0;
            o_mismatch_cnt  <= 16'd0;
            o_first_err_idx <= 16'd0;
            o_dut_valid_cnt <= 8'd0;
            o_gld_valid_cnt <= 8'd0;
            o_max_abs_err   <= 32'd0;
            o_sym_err_cnt   <= 16'd0;
        end else if (!i_algo_rst_n) begin
            // 每次 dut_runner 进入 R_RESET 时复位比较器状态
            cmp_state       <= C_IDLE;
            cmp_idx         <= 8'd0;
            cmp_limit       <= 8'd0;
            first_err_found <= 1'b0;
            peak_captured   <= 1'b0;
            o_cmp_done      <= 1'b0;
            o_any_mismatch  <= 1'b0;
        end else begin
            case (cmp_state)
                C_IDLE: begin
                    o_cmp_done <= 1'b0;
                    if (i_algo_clk_en && i_dut_fin && i_golden_fin) begin
                        // 此时 dut_clk 与 golden_clk 已因 finish 而门控停止
                        o_dut_valid_cnt <= dut_valid_cnt_w;
                        o_gld_valid_cnt <= gld_valid_cnt_w;
                        cmp_limit <= (dut_valid_cnt_w > gld_valid_cnt_w)
                                     ? ((dut_valid_cnt_w > 8'd128) ? 8'd128 : dut_valid_cnt_w)
                                     : ((gld_valid_cnt_w > 8'd128) ? 8'd128 : gld_valid_cnt_w);
                        cmp_idx         <= 8'd0;
                        o_mismatch_cnt  <= 16'd0;
                        o_first_err_idx <= 16'hFFFF;
                        o_max_abs_err   <= 32'd0;
                        o_sym_err_cnt   <= 16'd0;
                        first_err_found <= 1'b0;
                        peak_dut_val    <= 32'd0;
                        peak_gld_val    <= 32'd0;
                        peak_captured   <= 1'b0;
                        next_sym_idx    <= eff_sym_offset;
                        sym_checked     <= 8'd0;

                        if ((dut_valid_cnt_w == 8'd0) && (gld_valid_cnt_w == 8'd0)) begin
                            o_any_mismatch <= 1'b1; // 零输出视作故障
                            o_dut_rep_word <= 32'd0;
                            o_gld_rep_word <= 32'd0;
                            o_cmp_done     <= 1'b1;
                            cmp_state      <= C_DONE;
                        end else begin
                            cmp_state <= C_READ;
                        end
                    end
                end

                C_READ: begin
                    cmp_state <= C_ACC;
                end

                C_ACC: begin
                    if (cmp_idx == eff_sym_offset) begin
                        peak_dut_val  <= cur_dut_s;
                        peak_gld_val  <= cur_gld_s;
                        peak_captured <= 1'b1;
                    end

                    if ((cmp_idx >= o_dut_valid_cnt) || (cmp_idx >= o_gld_valid_cnt) || (cur_dut_s != cur_gld_s)) begin
                        o_mismatch_cnt <= o_mismatch_cnt + 16'd1;
                        if (!first_err_found) begin
                            first_err_found <= 1'b1;
                            o_first_err_idx <= {8'd0, cmp_idx};
                            o_dut_rep_word  <= cur_dut_s;
                            o_gld_rep_word  <= cur_gld_s;
                        end
                    end

                    if (cur_abs32 > o_max_abs_err) begin
                        o_max_abs_err <= cur_abs32;
                    end

                    if ((cmp_idx == next_sym_idx) && (sym_checked < eff_num_syms)) begin
                        if ((cmp_idx >= o_dut_valid_cnt) || (cmp_idx >= o_gld_valid_cnt) || (cur_dut_s[31] != cur_gld_s[31])) begin
                            o_sym_err_cnt <= o_sym_err_cnt + 16'd1;
                        end
                        sym_checked  <= sym_checked + 8'd1;
                        next_sym_idx <= next_sym_idx + eff_sym_step;
                    end

                    if (cmp_idx + 8'd1 >= cmp_limit) begin
                        if (!first_err_found) begin
                            // 若所有样本均相同，检查总有效拍数是否一致
                            if (o_dut_valid_cnt != o_gld_valid_cnt) begin
                                o_dut_rep_word <= {24'd0, o_dut_valid_cnt};
                                o_gld_rep_word <= {24'd0, o_gld_valid_cnt};
                                o_any_mismatch <= 1'b1;
                            end else begin
                                o_dut_rep_word <= (cmp_idx == eff_sym_offset) ? cur_dut_s : (peak_captured ? peak_dut_val : cur_dut_s);
                                o_gld_rep_word <= (cmp_idx == eff_sym_offset) ? cur_gld_s : (peak_captured ? peak_gld_val : cur_gld_s);
                                o_any_mismatch <= 1'b0;
                            end
                        end else begin
                            o_any_mismatch <= 1'b1;
                        end
                        o_cmp_done <= 1'b1;
                        cmp_state  <= C_DONE;
                    end else begin
                        cmp_idx   <= cmp_idx + 8'd1;
                        cmp_state <= C_READ;
                    end
                end

                C_DONE: begin
                    o_cmp_done <= 1'b1;
                end

                default: cmp_state <= C_IDLE;
            endcase
        end
    end

endmodule
