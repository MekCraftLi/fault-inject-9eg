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

    // 2. bram_ctrl 与系统各模块互连信号
    wire [31:0] param1;
    wire [31:0] param2;
    wire [31:0] dut_result;

    wire [31:0] execution_cyc_length;
    wire [31:0] inject_cycle;
    wire [ 7:0] ia_upper;
    wire [31:0] ia_lower;
    wire        inject_strobe;
    wire        inject_enable;
    wire        reset_rtl;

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

    // 44 位指令字拼装逻辑
    wire [43:0] command_code;
    assign command_code = {ia_upper[7:4], ia_upper[3:0], 4'b0000, ia_lower[31:0]};

    // 4.1 fault_inj_fsm <-> sem_cmd_ctrl 互联信号
    wire        fsm_sem_init_done;
    wire [ 3:0] fsm_state;
    wire        cmd_req_toggle;
    wire [ 7:0] cmd_opcode;
    wire [31:0] cmd_lfa;
    wire        cmd_ack_toggle;
    wire        cmd_timeout;
    wire        sem_cmd_strobe;
    wire [43:0] sem_cmd_code;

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

    /**
     * @brief 状态机
     */
    fault_inj_fsm fault_inj_fsm_inst (
        .clk             (pl_clk),
        .rst             (pl_rst),
        .i_sem_init      (status_initialization),
        .i_sem_obs       (status_observation),
        .o_sem_init_done (fsm_sem_init_done),
        .o_sem_fsm_state (fsm_state),

        .o_cmd_req_toggle(cmd_req_toggle),
        .o_cmd_opcode    (cmd_opcode),
        .o_cmd_lfa       (cmd_lfa),
        .i_cmd_ack_toggle(cmd_ack_toggle),
        .i_cmd_timeout   (cmd_timeout)
    );

    sem_cmd_ctrl sem_cmd_ctrl_inst (
        .clk         (pl_clk),
        .rst         (pl_rst),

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
	

    // =========================================================================
    // 模块 2: BRAM 寄存器映射控制
    // =========================================================================
    bram_ctrl bram_ctrl_inst (
        .clk     (bram_clk),
        .rst_n   (!bram_rst),
        .en      (bram_en),
        .we      (bram_we),
        .addr    (bram_addr),
        .data_in (bram_wr_data),
        .data_out(bram_rd_data),

        // 加法器数据接口
        .param1    (param1),
        .param2    (param2),
        .dut_result(dut_result),

        // 测试与注错控制接口
        .execution_cyc_length(execution_cyc_length),
        .inject_cycle        (inject_cycle),
        .ia_upper            (ia_upper),
        .ia_lower            (ia_lower),
        .inject_strobe       (inject_strobe),
        .inject_enable       (inject_enable),
        .reset_rtl           (reset_rtl),

        // 状态反馈接口
        .status_injection     (status_injection),
        .status_observation   (status_observation),
        .status_initialization(status_initialization),
        .command_busy         (command_busy),
        .current_cycle        (current_cycle),
        .expired_cycle        (expired_cycle)
    );

    // =========================================================================
    // 模块 3: 故障注入管理与时钟门控 (FIM)
    // =========================================================================
    fim fim_inst (
        .clk  (pl_clk),
        .rst_n(!reset_rtl), // reset_rtl 为 1 时复位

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
    // 模块 4: 被测对象 (DUT 加法器)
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
    // 模块 5: SEM Ultra+ 硬件控制器与原语集成
    // =========================================================================
    sem_ultra_0_support sem_support_inst (
        .icap_clk(pl_clk),

        // 巡检状态(Observation, Detect_only, Diagnostic_scan) 的时候，读取完成一个配置帧之后，发出一个周期的脉冲
        .status_heartbeat      (status_heartbeat),

        // 状态1. SEM正在初始化
        .status_initialization (status_initialization),

        // 状态2. SEM正在巡检
        .status_observation    (status_observation),

        // 状态3. SEM正在执行注错
        .status_injection      (status_injection),

        // 状态4. SEM正在纠错
        .status_correction     (status_correction),
        // 状态4.1 纠错是否成功，1表示不成功，超出ECC纠错能力
        .status_uncorrectable  (status_uncorrectable),

        // 状态5. SEM正在分类错误
        .status_classification (status_classification),
        // 状态5.1 分类之后的错误是否是essential
        .status_essential      (status_essential),

        // 诊断扫描中，进行全片扫描
        .status_diagnostic_scan(status_diagnostic_scan),

        // 关闭纠错功能，只进行巡检，遇到错误之后拉低
        .status_detect_only    (status_detect_only),




        .uart_tx(),
        .uart_rx(1'b1),


        // 必须要求command_busy为低时有效
        .command_strobe(sem_cmd_strobe),

        // strobe被采样之后，置高，表示正在解析和执行命令
        .command_busy  (command_busy),


        // 命令码，44bit，低32bit为{SLR(2), Frame(18), Word(7), Bit(5)}, 
        // 采样：command_strobe为高，并且clk为上升沿时候采样
        .command_code  (sem_cmd_code),



        // 外部仲裁器要求尽快释放ICAP
        .cap_rel(1'b0),

        // 外部仲裁器准许使用ICAP
        .cap_gnt(1'b1),

        // SEM向外部仲裁器申请使用ICAP
        .cap_req(cap_req),


        // 外部错误检查
        .aux_error_cr_ne(1'b0),
        .aux_error_cr_es(1'b0),
        .aux_error_uc   (1'b0)
    );

endmodule
