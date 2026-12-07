`timescale 1 ps / 1 ps (* DONT_TOUCH = "TRUE" *)
module top ();

    // 1. BD 接口信号 (连 axi_bus_wrapper)
    wire [12:0] bram_addr;
    wire        bram_clk;
    wire [31:0] bram_wr_data;
    wire [31:0] bram_rd_data;
    wire        bram_en;
    wire        bram_rst;
    wire [ 3:0] bram_we;
    wire        pl_clk;
    wire [ 0:0] pl_rst;

    // 2. DUT 与 Golden 隔离运行信号
    wire [31:0] param1;
    wire [31:0] param2;
    wire [31:0] exec_cycles_cfg;
    wire [31:0] eff_cycles;
    wire        algo_run_rst_n;
    wire        algo_run_clk_en;

    wire        dut_clk;
    wire        dut_finish;
    wire [31:0] dut_raw_result;
    wire        dut_sync_rst;
    wire        dut_valid_in;
    wire signed [15:0] dut_data_in_i;
    wire signed [15:0] dut_data_in_q;
    wire        dut_valid_out;
    wire signed [31:0] dut_data_out_i;
    wire signed [31:0] dut_data_out_q;

    wire        golden_clk;
    wire        golden_finish;
    wire [31:0] golden_raw_result;
    wire        gld_sync_rst;
    wire        gld_valid_in;
    wire signed [15:0] gld_data_in_i;
    wire signed [15:0] gld_data_in_q;
    wire        gld_valid_out;
    wire signed [31:0] gld_data_out_i;
    wire signed [31:0] gld_data_out_q;

    wire        rrc_cmp_done;
    wire        rrc_any_mismatch;
    wire [ 7:0] rrc_sample_len;
    wire [ 7:0] rrc_flush_len;
    wire [ 7:0] rrc_sym_offset;
    wire [ 7:0] rrc_sym_step;
    wire [ 7:0] rrc_num_syms;
    wire [ 6:0] rrc_dut_stim_idx;
    wire [31:0] rrc_dut_stim_iq;
    wire [ 6:0] rrc_gld_stim_idx;
    wire [31:0] rrc_gld_stim_iq;
    wire [15:0] rrc_mismatch_cnt;
    wire [15:0] rrc_first_err_idx;
    wire [ 7:0] rrc_dut_valid_cnt;
    wire [ 7:0] rrc_gld_valid_cnt;
    wire [31:0] rrc_max_abs_err;
    wire [15:0] rrc_sym_err_cnt;
    wire [ 6:0] rrc_ps_out_rd_addr;
    wire signed [31:0] rrc_ps_dut_out_i_rdata;
    wire signed [31:0] rrc_ps_gld_out_i_rdata;
    wire signed [31:0] rrc_ps_dut_out_q_rdata;
    wire signed [31:0] rrc_ps_gld_out_q_rdata;

    // 3. SEM 状态与原语控制信号
    wire status_heartbeat;
    wire status_injection;
    wire status_observation;
    wire status_initialization;
    wire status_correction;
    wire status_classification;
    wire status_diagnostic_scan;
    wire status_detect_only;
    wire status_essential;
    wire status_uncorrectable;
    wire command_busy;
    wire cap_req;

    // 3.1 Monitor 字节流接口
    wire [ 7:0] mon_txdata;
    wire        mon_txwrite;
    wire        mon_txfull;
    wire [ 7:0] mon_rxdata;
    wire        mon_rxread;
    wire        mon_rxempty;

    // 3.2 控制器互联信号
    wire [31:0] bram_sem_addr;
    wire [ 7:0] bram_sem_opcode;
    wire [43:0] bram_sem_command_code;
    wire        ps_req_toggle;
    wire        soft_reset;
    wire        sys_rst = pl_rst[0] | soft_reset;

    wire        fsm_sem_init_done;
    wire [ 3:0] fsm_state;
    wire        fsm_ack_toggle;
    wire [ 2:0] fsm_err_code;
    wire [31:0] fsm_pre_word;
    wire [31:0] fsm_post_word;
    wire        fsm_pre_bit;
    wire        fsm_post_bit;
    wire [ 3:0] fsm_fail_count;
    wire [31:0] fsm_dut_result;
    wire [31:0] fsm_golden_result;
    wire        fsm_dut_mismatch;

    wire        cmd_req_toggle;
    wire [ 7:0] cmd_opcode;
    wire [31:0] cmd_lfa;
    wire        cmd_ack_toggle;
    wire        cmd_timeout;
    wire        sem_cmd_strobe;
    wire [43:0] sem_cmd_code;

    wire        qry_req_toggle;
    wire [31:0] qry_lfa;
    wire        qry_ack_toggle;
    wire [31:0] qry_word_data;
    wire        qry_bit_val;
    wire        qry_timeout;
    wire [ 2:0] qry_dbg_state;
    wire [ 6:0] qry_dbg_word_cnt;
    wire        qry_dbg_echo_seen;

    wire        dut_req_toggle;
    wire        dut_ack_toggle;
    wire [31:0] runner_dut_result;
    wire [31:0] runner_golden_result;
    wire        runner_mismatch;
    wire        runner_timeout;

    wire        sem_any_busy =
        status_correction |
        status_classification |
        status_diagnostic_scan |
        status_detect_only |
        command_busy;

    // =========================================================================
    // 模块 1: Block Design 顶层包装
    // =========================================================================
    axi_bus_wrapper bd_inst (
        .BRAM_PORTA_0_addr(bram_addr),
        .BRAM_PORTA_0_clk (bram_clk),
        .BRAM_PORTA_0_din (bram_wr_data),
        .BRAM_PORTA_0_dout(bram_rd_data),
        .BRAM_PORTA_0_en  (bram_en),
        .BRAM_PORTA_0_rst (bram_rst),
        .BRAM_PORTA_0_we  (bram_we),
        .pl_clk           (pl_clk),
        .pl_rst           (pl_rst)
    );

    // =========================================================================
    // 模块 2: 故障注入编排主状态机 & SEM 驱动层
    // =========================================================================
    fault_inj_fsm fault_inj_fsm_inst (
        .clk             (pl_clk),
        .rst             (pl_rst[0]),
        .i_soft_rst      (soft_reset),
        .i_sem_init      (status_initialization),
        .i_sem_obs       (status_observation),
        .i_sem_inj       (status_injection),
        .i_sem_busy      (sem_any_busy),

        .i_ps_req_toggle (ps_req_toggle),
        .i_ps_opcode     (bram_sem_opcode),
        .i_ps_lfa        (bram_sem_addr),
        .o_sem_init_done (fsm_sem_init_done),
        .o_sem_fsm_state (fsm_state),
        .o_pl_ack_toggle (fsm_ack_toggle),
        .o_err_code      (fsm_err_code),
        .o_pre_word      (fsm_pre_word),
        .o_post_word     (fsm_post_word),
        .o_pre_bit       (fsm_pre_bit),
        .o_post_bit      (fsm_post_bit),
        .o_fail_count    (fsm_fail_count),
        .o_dut_result    (fsm_dut_result),
        .o_golden_result (fsm_golden_result),
        .o_dut_mismatch  (fsm_dut_mismatch),

        .o_cmd_req_toggle(cmd_req_toggle),
        .o_cmd_opcode    (cmd_opcode),
        .o_cmd_lfa       (cmd_lfa),
        .i_cmd_ack_toggle(cmd_ack_toggle),
        .i_cmd_timeout   (cmd_timeout),

        .o_qry_req_toggle(qry_req_toggle),
        .o_qry_lfa       (qry_lfa),
        .i_qry_ack_toggle(qry_ack_toggle),
        .i_qry_word_data (qry_word_data),
        .i_qry_bit_val   (qry_bit_val),
        .i_qry_timeout   (qry_timeout),

        .o_dut_req_toggle(dut_req_toggle),
        .i_dut_ack_toggle(dut_ack_toggle),
        .i_dut_result    (runner_dut_result),
        .i_golden_result (runner_golden_result),
        .i_dut_mismatch  (runner_mismatch),
        .i_dut_timeout   (runner_timeout)
    );

    sem_cmd_ctrl sem_cmd_ctrl_inst (
        .clk         (pl_clk),
        .rst         (sys_rst),

        .i_req_toggle(cmd_req_toggle),
        .i_cmd_opcode(cmd_opcode),
        .i_lfa       (cmd_lfa),
        .o_ack_toggle(cmd_ack_toggle),
        .o_timeout   (cmd_timeout),

        .i_sem_busy  (command_busy),
        .i_sem_obs   (status_observation),
        .i_sem_inj   (status_injection),
        .o_sem_strobe(sem_cmd_strobe),
        .o_sem_code  (sem_cmd_code)
    );

    sem_query_ctrl sem_query_ctrl_inst (
        .clk          (pl_clk),
        .rst          (sys_rst),

        .i_req_toggle (qry_req_toggle),
        .i_lfa        (qry_lfa),
        .o_ack_toggle (qry_ack_toggle),
        .o_word_data  (qry_word_data),
        .o_bit_val    (qry_bit_val),
        .o_timeout    (qry_timeout),

        .i_mon_txdata    (mon_txdata),
        .i_mon_txwrite   (mon_txwrite),
        .o_mon_txfull    (mon_txfull),
        .o_mon_rxdata    (mon_rxdata),
        .i_mon_rxread    (mon_rxread),
        .o_mon_rxempty   (mon_rxempty),

        .o_dbg_state     (qry_dbg_state),
        .o_dbg_word_cnt  (qry_dbg_word_cnt),
        .o_dbg_echo_seen (qry_dbg_echo_seen)
    );

    dut_runner dut_runner_inst (
        .clk             (pl_clk),
        .rst             (sys_rst),

        .i_req_toggle    (dut_req_toggle),
        .i_exec_cycles   (exec_cycles_cfg),
        .o_ack_toggle    (dut_ack_toggle),
        .o_dut_result    (runner_dut_result),
        .o_golden_result (runner_golden_result),
        .o_mismatch      (runner_mismatch),
        .o_timeout       (runner_timeout),

        .o_run_rst_n     (algo_run_rst_n),
        .o_run_clk_en    (algo_run_clk_en),
        .o_eff_cycles    (eff_cycles),
        .i_dut_done      (rrc_cmp_done),
        .i_golden_done   (rrc_cmp_done),
        .i_extra_mismatch(rrc_any_mismatch),
        .i_dut_raw_res   (dut_raw_result),
        .i_golden_raw_res(golden_raw_result)
    );

    // =========================================================================
    // 模块 3: BRAM 寄存器映射控制
    // =========================================================================
    bram_ctrl bram_ctrl_inst (
        .clk     (bram_clk),
        .rst     (bram_rst),
        .en      (bram_en),
        .we      (bram_we),
        .addr    (bram_addr),
        .data_in (bram_wr_data),
        .data_out(bram_rd_data),

        // SEM 控制与反馈接口
        .sem_command_addr         (bram_sem_addr),
        .sem_command_type         (bram_sem_opcode),
        .sem_command_code         (bram_sem_command_code),
        .sem_status_initialization(status_initialization),
        .sem_status_observation   (status_observation),
        .sem_status_injection     (status_injection),
        .sem_status_classification(status_classification),
        .sem_init_done            (fsm_sem_init_done),

        // DUT/Golden 配置
        .dut_param1     (param1),
        .dut_param2     (param2),
        .dut_exec_cycles(exec_cycles_cfg),

        // RRC 参数与多样本交互
        .rrc_sample_len        (rrc_sample_len),
        .rrc_flush_len         (rrc_flush_len),
        .rrc_sym_offset        (rrc_sym_offset),
        .rrc_sym_step          (rrc_sym_step),
        .rrc_num_syms          (rrc_num_syms),
        .rrc_dut_stim_idx      (rrc_dut_stim_idx),
        .rrc_dut_stim_iq       (rrc_dut_stim_iq),
        .rrc_gld_stim_idx      (rrc_gld_stim_idx),
        .rrc_gld_stim_iq       (rrc_gld_stim_iq),
        .rrc_mismatch_cnt      (rrc_mismatch_cnt),
        .rrc_first_err_idx     (rrc_first_err_idx),
        .rrc_dut_valid_cnt     (rrc_dut_valid_cnt),
        .rrc_gld_valid_cnt     (rrc_gld_valid_cnt),
        .rrc_max_abs_err       (rrc_max_abs_err),
        .rrc_sym_err_cnt       (rrc_sym_err_cnt),
        .rrc_ps_out_rd_addr    (rrc_ps_out_rd_addr),
        .rrc_ps_dut_out_i_rdata(rrc_ps_dut_out_i_rdata),
        .rrc_ps_gld_out_i_rdata(rrc_ps_gld_out_i_rdata),
        .rrc_ps_dut_out_q_rdata(rrc_ps_dut_out_q_rdata),
        .rrc_ps_gld_out_q_rdata(rrc_ps_gld_out_q_rdata),

        // 状态机反馈、回读与计算结果
        .fsm_status    (fsm_state),
        .fsm_ack       (fsm_ack_toggle),
        .fsm_err_code  (fsm_err_code),
        .qry_pre_bit   (fsm_pre_bit),
        .qry_post_bit  (fsm_post_bit),
        .qry_fail_count(fsm_fail_count),
        .qry_pre_word  (fsm_pre_word),
        .qry_post_word (fsm_post_word),
        .dut_result    (fsm_dut_result),
        .golden_result (fsm_golden_result),
        .dut_mismatch  (fsm_dut_mismatch),
        .ps_req_toggle (ps_req_toggle),
        .soft_reset    (soft_reset)
    );

    // =========================================================================
    // 模块 4: 被测与黄金 RRC 匹配滤波器双通道时钟门控 (FIM) 及流式对比
    // =========================================================================
    fim fim_dut_inst (
        .clk            (pl_clk),
        .rst_n          (algo_run_rst_n),
        .cycle_to_finish(eff_cycles),
        .cycle_to_inject(32'hFFFF_FFFF), // 先注错后运行：运行期间不触发脉冲
        .dut_clk_en     (algo_run_clk_en),
        .current_cycle  (),
        .initialized    (),
        .finish         (dut_finish),
        .inject_pulse   (),
        .dut_clk        (dut_clk)
    );

    (* DONT_TOUCH = "TRUE" *)
    rrc_iq_dsp dut_inst (
        .clk       (dut_clk),
        .reset     (~algo_run_rst_n),
        .clk_enable(1'b1),
        .syncReset (dut_sync_rst),
        .validIn   (dut_valid_in),
        .dataIn_i  (dut_data_in_i),
        .dataIn_q  (dut_data_in_q),
        .validOut  (dut_valid_out),
        .dataOut_i (dut_data_out_i),
        .dataOut_q (dut_data_out_q)
    );

    fim fim_golden_inst (
        .clk            (pl_clk),
        .rst_n          (algo_run_rst_n),
        .cycle_to_finish(eff_cycles),
        .cycle_to_inject(32'hFFFF_FFFF),
        .dut_clk_en     (algo_run_clk_en),
        .current_cycle  (),
        .initialized    (),
        .finish         (golden_finish),
        .inject_pulse   (),
        .dut_clk        (golden_clk)
    );

    (* DONT_TOUCH = "TRUE" *)
    rrc_iq_dsp golden_inst (
        .clk       (golden_clk),
        .reset     (~algo_run_rst_n),
        .clk_enable(1'b1),
        .syncReset (gld_sync_rst),
        .validIn   (gld_valid_in),
        .dataIn_i  (gld_data_in_i),
        .dataIn_q  (gld_data_in_q),
        .validOut  (gld_valid_out),
        .dataOut_i (gld_data_out_i),
        .dataOut_q (gld_data_out_q)
    );

    rrc_dut_channel rrc_channel_inst (
        .pl_clk              (pl_clk),
        .sys_rst             (sys_rst),
        .i_algo_rst_n        (algo_run_rst_n),
        .i_algo_clk_en       (algo_run_clk_en),
        .i_dut_fin           (dut_finish),
        .i_golden_fin        (golden_finish),
        .i_sample_len        (rrc_sample_len),
        .i_flush_len         (rrc_flush_len),
        .i_sym_offset        (rrc_sym_offset),
        .i_sym_step          (rrc_sym_step),
        .i_num_syms          (rrc_num_syms),
        .o_dut_stim_idx      (rrc_dut_stim_idx),
        .i_dut_stim_iq       (rrc_dut_stim_iq),
        .o_gld_stim_idx      (rrc_gld_stim_idx),
        .i_gld_stim_iq       (rrc_gld_stim_iq),
        .dut_clk             (dut_clk),
        .o_dut_sync_rst      (dut_sync_rst),
        .o_dut_valid_in      (dut_valid_in),
        .o_dut_data_in_i     (dut_data_in_i),
        .o_dut_data_in_q     (dut_data_in_q),
        .i_dut_valid_out     (dut_valid_out),
        .i_dut_data_out_i    (dut_data_out_i),
        .i_dut_data_out_q    (dut_data_out_q),
        .golden_clk          (golden_clk),
        .o_gld_sync_rst      (gld_sync_rst),
        .o_gld_valid_in      (gld_valid_in),
        .o_gld_data_in_i     (gld_data_in_i),
        .o_gld_data_in_q     (gld_data_in_q),
        .i_gld_valid_out     (gld_valid_out),
        .i_gld_data_out_i    (gld_data_out_i),
        .i_gld_data_out_q    (gld_data_out_q),
        .o_cmp_done          (rrc_cmp_done),
        .o_any_mismatch      (rrc_any_mismatch),
        .o_dut_rep_word      (dut_raw_result),
        .o_gld_rep_word      (golden_raw_result),
        .o_mismatch_cnt      (rrc_mismatch_cnt),
        .o_first_err_idx     (rrc_first_err_idx),
        .o_dut_valid_cnt     (rrc_dut_valid_cnt),
        .o_gld_valid_cnt     (rrc_gld_valid_cnt),
        .o_max_abs_err       (rrc_max_abs_err),
        .o_sym_err_cnt       (rrc_sym_err_cnt),
        .i_ps_out_rd_addr    (rrc_ps_out_rd_addr),
        .o_ps_dut_out_i_rdata(rrc_ps_dut_out_i_rdata),
        .o_ps_gld_out_i_rdata(rrc_ps_gld_out_i_rdata),
        .o_ps_dut_out_q_rdata(rrc_ps_dut_out_q_rdata),
        .o_ps_gld_out_q_rdata(rrc_ps_gld_out_q_rdata)
    );

    // =========================================================================
    // 模块 5: SEM Ultra+ 硬件控制器与原语集成
    // =========================================================================
    sem_ultra_0_support sem_support_inst (
        .icap_clk(pl_clk),

        .status_heartbeat      (status_heartbeat),
        .status_initialization (status_initialization),
        .status_observation    (status_observation),
        .status_injection      (status_injection),
        .status_correction     (status_correction),
        .status_uncorrectable  (status_uncorrectable),
        .status_classification (status_classification),
        .status_essential      (status_essential),
        .status_diagnostic_scan(status_diagnostic_scan),
        .status_detect_only    (status_detect_only),

        // 直连 Monitor 字节流接口给 sem_query_ctrl
        .monitor_txdata (mon_txdata),
        .monitor_txwrite(mon_txwrite),
        .monitor_txfull (mon_txfull),
        .monitor_rxdata (mon_rxdata),
        .monitor_rxread (mon_rxread),
        .monitor_rxempty(mon_rxempty),

        .command_strobe(sem_cmd_strobe),
        .command_busy  (command_busy),
        .command_code  (sem_cmd_code),

        .cap_rel(1'b0),
        .cap_gnt(1'b1),
        .cap_req(cap_req),

        .aux_error_cr_ne(1'b0),
        .aux_error_cr_es(1'b0),
        .aux_error_uc   (1'b0)
    );

    // =========================================================================
    // 模块 6: 全链路在线抓取调试核心 (ILA: 27 路探针 + 8192 深度 + Capture Control)
    // =========================================================================
    wire [7:0] sem_status_bus = {
        status_initialization,
        status_observation,
        status_injection,
        status_correction,
        status_classification,
        status_essential,
        status_uncorrectable,
        command_busy
    };
    wire ila_mon_rx_xfer = mon_rxread & (~mon_rxempty);
    wire ila_bram_wr     = bram_en & (|bram_we);

    reg [3:0] ila_fsm_state_d1;
    reg [2:0] ila_qry_state_d1;
    reg [7:0] ila_sem_status_d1;
    reg       ila_ps_req_d1;
    reg       ila_fsm_ack_d1;
    reg       ila_soft_rst_d1;
    reg       ila_dut_fin_d1;
    reg       ila_gld_fin_d1;
    reg [2:0] ila_err_code_d1;

    always @(posedge pl_clk) begin
        if (pl_rst[0]) begin
            ila_fsm_state_d1  <= 4'd0;
            ila_qry_state_d1  <= 3'd0;
            ila_sem_status_d1 <= 8'd0;
            ila_ps_req_d1     <= 1'b0;
            ila_fsm_ack_d1    <= 1'b0;
            ila_soft_rst_d1   <= 1'b0;
            ila_dut_fin_d1    <= 1'b0;
            ila_gld_fin_d1    <= 1'b0;
            ila_err_code_d1   <= 3'd0;
        end else begin
            ila_fsm_state_d1  <= fsm_state;
            ila_qry_state_d1  <= qry_dbg_state;
            ila_sem_status_d1 <= sem_status_bus;
            ila_ps_req_d1     <= ps_req_toggle;
            ila_fsm_ack_d1    <= fsm_ack_toggle;
            ila_soft_rst_d1   <= soft_reset;
            ila_dut_fin_d1    <= dut_finish;
            ila_gld_fin_d1    <= golden_finish;
            ila_err_code_d1   <= fsm_err_code;
        end
    end

    // 事件合并门控信号：在 Hardware Manager 中作 Capture Control 条件时，
    // 一帧 8192 深度即可完整记录横跨数毫秒的 Q 回读全字节、注错重试与 DUT/Golden 运行过程
    wire ila_sample_qual =
        mon_txwrite |
        ila_mon_rx_xfer |
        sem_cmd_strobe |
        ila_bram_wr |
        algo_run_clk_en |
        (~algo_run_rst_n) |
        (fsm_state      != ila_fsm_state_d1) |
        (qry_dbg_state  != ila_qry_state_d1) |
        (sem_status_bus != ila_sem_status_d1) |
        (ps_req_toggle  != ila_ps_req_d1) |
        (fsm_ack_toggle != ila_fsm_ack_d1) |
        (soft_reset     != ila_soft_rst_d1) |
        (dut_finish     != ila_dut_fin_d1) |
        (golden_finish  != ila_gld_fin_d1) |
        (fsm_err_code   != ila_err_code_d1);

    ila_0 ila_inst (
        .clk    (pl_clk),
        .probe0 (fsm_state),                                                      // [3:0]
        .probe1 (fsm_err_code),                                                   // [2:0]
        .probe2 (fsm_fail_count),                                                 // [3:0]
        .probe3 (fsm_sem_init_done),                                              // [0:0]
        .probe4 (ps_req_toggle),                                                  // [0:0]
        .probe5 (fsm_ack_toggle),                                                 // [0:0]
        .probe6 (bram_sem_opcode),                                                // [7:0]
        .probe7 (bram_sem_addr),                                                  // [31:0]
        .probe8 (sem_status_bus),                                                 // [7:0]
        .probe9 (sem_cmd_strobe),                                                 // [0:0]
        .probe10(sem_cmd_code[43:36]),                                            // [7:0]
        .probe11(qry_dbg_state),                                                  // [2:0]
        .probe12(mon_txwrite),                                                    // [0:0]
        .probe13(mon_txdata),                                                     // [7:0]
        .probe14(ila_mon_rx_xfer),                                                // [0:0]
        .probe15(mon_rxdata),                                                     // [7:0]
        .probe16(qry_dbg_word_cnt),                                               // [6:0]
        .probe17(qry_dbg_echo_seen),                                              // [0:0]
        .probe18(fsm_pre_word),                                                   // [31:0]
        .probe19(fsm_post_word),                                                  // [31:0]
        .probe20({algo_run_rst_n, algo_run_clk_en, dut_finish, golden_finish}),   // [3:0]
        .probe21(fsm_dut_result),                                                 // [31:0]
        .probe22(fsm_golden_result),                                              // [31:0]
        .probe23(fsm_dut_mismatch),                                               // [0:0]
        .probe24({bram_en, (|bram_we), soft_reset, cap_req, mon_rxempty, mon_txfull}), // [5:0]
        .probe25(bram_addr),                                                      // [12:0]
        .probe26(ila_sample_qual)                                                 // [0:0]
    );

endmodule
