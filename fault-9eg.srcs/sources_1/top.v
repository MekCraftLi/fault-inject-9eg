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

    // 2. FIM / DUT 预留互联信号
    wire [31:0] param1 = 32'd0;
    wire [31:0] param2 = 32'd0;
    wire [31:0] dut_result;

    wire [31:0] execution_cyc_length = 32'd0;
    wire [31:0] inject_cycle = 32'd0;
    wire        inject_enable = 1'b0;
    wire        reset_rtl = 1'b0;

    wire        status_injection;
    wire        status_observation;
    wire        status_initialization;
    wire        command_busy;
    wire [31:0] current_cycle;
    wire        expired_cycle;

    // 3. FIM 控制与时钟信号
    wire dut_clk;
    wire inject_pulse;

    // 4. SEM 状态与原语控制信号
    wire status_heartbeat;
    wire status_correction;
    wire status_classification;
    wire status_diagnostic_scan;
    wire status_detect_only;
    wire status_essential;
    wire status_uncorrectable;
    wire cap_req;

    // 4.1 Monitor 字节流接口
    wire [ 7:0] mon_txdata;
    wire        mon_txwrite;
    wire        mon_txfull;
    wire [ 7:0] mon_rxdata;
    wire        mon_rxread;
    wire        mon_rxempty;

    // 4.2 fault_inj_fsm <-> sem_cmd_ctrl <-> sem_query_ctrl <-> bram_ctrl 互联信号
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
        .rst             (sys_rst),
        .i_sem_init      (status_initialization),
        .i_sem_obs       (status_observation),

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
        .i_qry_timeout   (qry_timeout)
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

        .i_mon_txdata (mon_txdata),
        .i_mon_txwrite(mon_txwrite),
        .o_mon_txfull (mon_txfull),
        .o_mon_rxdata (mon_rxdata),
        .i_mon_rxread (mon_rxread),
        .o_mon_rxempty(mon_rxempty)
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

        // 状态机反馈与回读数据
        .fsm_status   (fsm_state),
        .fsm_ack      (fsm_ack_toggle),
        .fsm_err_code (fsm_err_code),
        .qry_pre_bit  (fsm_pre_bit),
        .qry_post_bit (fsm_post_bit),
        .qry_pre_word (fsm_pre_word),
        .qry_post_word(fsm_post_word),
        .ps_req_toggle(ps_req_toggle),
        .soft_reset   (soft_reset)
    );

    // =========================================================================
    // 模块 4: 故障注入管理与时钟门控 (FIM)
    // =========================================================================
    fim fim_inst (
        .clk  (pl_clk),
        .rst_n(!reset_rtl),

        .cycle_to_finish(execution_cyc_length),
        .cycle_to_inject(inject_cycle),
        .dut_clk_en     (inject_enable),

        .current_cycle(current_cycle),
        .initialized  (),
        .finish       (expired_cycle),

        .inject_pulse(inject_pulse),
        .dut_clk     (dut_clk)
    );

    // =========================================================================
    // 模块 5: 被测对象 (DUT 加法器)
    // =========================================================================
    (* DONT_TOUCH = "TRUE" *)
    adder_dut dut_inst (
        .clk   (dut_clk),
        .rst_n (!reset_rtl),
        .param1(param1),
        .param2(param2),
        .result(dut_result)
    );

    // =========================================================================
    // 模块 6: SEM Ultra+ 硬件控制器与原语集成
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

endmodule
