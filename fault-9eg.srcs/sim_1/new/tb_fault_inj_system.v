`timescale 1 ns / 1 ps

/**
 * @brief 全流程系统级联合仿真 Testbench:
 *        bram_ctrl + fault_inj_fsm + sem_cmd_ctrl + sem_query_ctrl + dut_runner
 *        + 双通道 fim (BUFGCE) + 双实例 adder_dut (dut_inst & golden_inst)
 *        + PG187 SEM Ultra+ 行为模型 (支持：一次翻转成功、重试 N 次后成功、超 10 次失败上报)
 */
module tb_fault_inj_system;

    reg clk = 1'b0;
    reg rst = 1'b1;

    // 100 MHz 时钟
    always #5 clk = ~clk;

    // BRAM 接口信号 (PS AXI-BRAM Master 模拟)
    reg         bram_en = 1'b0;
    reg  [ 3:0] bram_we = 4'h0;
    reg  [12:0] bram_addr = 13'd0;
    reg  [31:0] bram_din = 32'd0;
    wire [31:0] bram_dout;

    // 互联信号
    wire [31:0] bram_sem_addr;
    wire [ 7:0] bram_sem_opcode;
    wire [43:0] bram_sem_command_code;
    wire [31:0] param1;
    wire [31:0] param2;
    wire [31:0] exec_cycles_cfg;
    wire        ps_req_toggle;
    wire        soft_reset;
    wire        sys_rst = rst | soft_reset;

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

    wire        dut_req_toggle;
    wire        dut_ack_toggle;
    wire [31:0] runner_dut_result;
    wire [31:0] runner_golden_result;
    wire        runner_mismatch;
    wire        runner_timeout;

    wire        algo_run_rst_n;
    wire        algo_run_clk_en;
    wire [31:0] eff_cycles;
    wire        dut_clk;
    wire        dut_finish;
    wire [31:0] dut_raw_result;
    wire        golden_clk;
    wire        golden_finish;
    wire [31:0] golden_raw_result;

    // SEM 行为模型引脚
    reg         sem_status_init = 1'b0;
    reg         sem_status_obs = 1'b0;
    reg         sem_status_inj = 1'b0;
    reg         sem_status_cls = 1'b0;
    reg         sem_cmd_busy = 1'b0;

    reg  [ 7:0] mon_txdata = 8'd0;
    reg         mon_txwrite = 1'b0;
    wire        mon_txfull;
    wire [ 7:0] mon_rxdata;
    reg         mon_rxread = 1'b0;
    wire        mon_rxempty;

    // 模拟 CRAM 存储与物理故障影响 (初值 0xCAFE_BABE 的 Bit 1 为 1；被翻转为 0 时，模拟加法器 LSB 被破坏)
    reg [31:0] cram_frame [0:92];
    wire [31:0] dut_faulted_result = (!cram_frame[22][1]) ? (dut_raw_result ^ 32'h0000_0001) : dut_raw_result;

    // 例化待测 RTL 模块群
    bram_ctrl u_bram_ctrl (
        .rst                      (rst),
        .clk                      (clk),
        .en                       (bram_en),
        .addr                     (bram_addr),
        .data_in                  (bram_din),
        .data_out                 (bram_dout),
        .we                       (bram_we),
        .sem_command_addr         (bram_sem_addr),
        .sem_command_type         (bram_sem_opcode),
        .sem_command_code         (bram_sem_command_code),
        .sem_status_initialization(sem_status_init),
        .sem_status_observation   (sem_status_obs),
        .sem_status_injection     (sem_status_inj),
        .sem_status_classification(sem_status_cls),
        .sem_init_done            (fsm_sem_init_done),
        .dut_param1               (param1),
        .dut_param2               (param2),
        .dut_exec_cycles          (exec_cycles_cfg),
        .rrc_sample_len           (),
        .rrc_flush_len            (),
        .rrc_sym_offset           (),
        .rrc_sym_step             (),
        .rrc_num_syms             (),
        .rrc_dut_stim_idx         (7'd0),
        .rrc_dut_stim_sample      (),
        .rrc_gld_stim_idx         (7'd0),
        .rrc_gld_stim_sample      (),
        .rrc_mismatch_cnt         (16'd0),
        .rrc_first_err_idx        (16'd0),
        .rrc_dut_valid_cnt        (8'd0),
        .rrc_gld_valid_cnt        (8'd0),
        .rrc_max_abs_err          (32'd0),
        .rrc_sym_err_cnt          (16'd0),
        .rrc_ps_out_rd_addr       (),
        .rrc_ps_dut_out_rdata     (32'd0),
        .rrc_ps_gld_out_rdata     (32'd0),
        .fsm_status               (fsm_state),
        .fsm_ack                  (fsm_ack_toggle),
        .fsm_err_code             (fsm_err_code),
        .qry_pre_bit              (fsm_pre_bit),
        .qry_post_bit             (fsm_post_bit),
        .qry_fail_count           (fsm_fail_count),
        .qry_pre_word             (fsm_pre_word),
        .qry_post_word            (fsm_post_word),
        .dut_result               (fsm_dut_result),
        .golden_result            (fsm_golden_result),
        .dut_mismatch             (fsm_dut_mismatch),
        .ps_req_toggle            (ps_req_toggle),
        .soft_reset               (soft_reset)
    );

    fault_inj_fsm #(
        .MAX_FAIL_LIMIT(4'd10)
    ) u_fsm (
        .clk             (clk),
        .rst             (rst),
        .i_soft_rst      (soft_reset),
        .i_sem_init      (sem_status_init),
        .i_sem_obs       (sem_status_obs),
        .i_sem_inj       (sem_status_inj),
        .i_sem_busy      (sem_cmd_busy | sem_status_cls),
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

    sem_cmd_ctrl #(
        .TIMEOUT_CYCLES(32'd5000)
    ) u_cmd_ctrl (
        .clk         (clk),
        .rst         (sys_rst),
        .i_req_toggle(cmd_req_toggle),
        .i_cmd_opcode(cmd_opcode),
        .i_lfa       (cmd_lfa),
        .o_ack_toggle(cmd_ack_toggle),
        .o_timeout   (cmd_timeout),
        .i_sem_busy  (sem_cmd_busy),
        .i_sem_obs   (sem_status_obs),
        .i_sem_inj   (sem_status_inj),
        .o_sem_strobe(sem_cmd_strobe),
        .o_sem_code  (sem_cmd_code)
    );

    sem_query_ctrl #(
        .TIMEOUT_CYCLES(32'd5000)
    ) u_qry_ctrl (
        .clk          (clk),
        .rst          (sys_rst),
        .i_req_toggle (qry_req_toggle),
        .i_lfa        (qry_lfa),
        .o_ack_toggle (qry_ack_toggle),
        .o_word_data  (qry_word_data),
        .o_bit_val    (qry_bit_val),
        .o_timeout    (qry_timeout),
        .i_mon_txdata   (mon_txdata),
        .i_mon_txwrite  (mon_txwrite),
        .o_mon_txfull   (mon_txfull),
        .o_mon_rxdata   (mon_rxdata),
        .i_mon_rxread   (mon_rxread),
        .o_mon_rxempty  (mon_rxempty),
        .o_dbg_state    (),
        .o_dbg_word_cnt (),
        .o_dbg_echo_seen()
    );

    dut_runner #(
        .TIMEOUT_CYCLES(32'd5000)
    ) u_dut_runner (
        .clk             (clk),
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
        .i_dut_done      (dut_finish),
        .i_golden_done   (golden_finish),
        .i_extra_mismatch(1'b0),
        .i_dut_raw_res   (dut_faulted_result),
        .i_golden_raw_res(golden_raw_result)
    );

    fim u_fim_dut (
        .clk            (clk),
        .rst_n          (algo_run_rst_n),
        .cycle_to_finish(eff_cycles),
        .cycle_to_inject(32'hFFFF_FFFF),
        .dut_clk_en     (algo_run_clk_en),
        .current_cycle  (),
        .initialized    (),
        .finish         (dut_finish),
        .inject_pulse   (),
        .dut_clk        (dut_clk)
    );

    adder_dut u_dut (
        .clk   (dut_clk),
        .rst_n (algo_run_rst_n),
        .param1(param1),
        .param2(param2),
        .result(dut_raw_result)
    );

    fim u_fim_golden (
        .clk            (clk),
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

    adder_dut u_golden (
        .clk   (golden_clk),
        .rst_n (algo_run_rst_n),
        .param1(param1),
        .param2(param2),
        .result(golden_raw_result)
    );

    // =========================================================================
    // PG187 SEM Ultra+ 行为级模型
    // =========================================================================
    localparam [6:0] MASKED_WORD = 7'd46; // Word 46 永远失败 (测试 >10 次中止)
    localparam [6:0] FLAKY_WORD  = 7'd25; // Word 25 前 3 次失败、第 4 次成功 (测试重试恢复)
    integer flaky_attempts = 0;

    task automatic sem_send_str_byte(input [7:0] b);
        begin
            @(posedge clk);
            while (mon_txfull) @(posedge clk);
            mon_txdata  <= b;
            mon_txwrite <= 1'b1;
            @(posedge clk);
            mon_txwrite <= 1'b0;
        end
    endtask

    task automatic sem_send_hex32(input [31:0] v);
        integer k;
        reg [3:0] n;
        begin
            for (k = 7; k >= 0; k = k - 1) begin
                n = (v >> (k * 4)) & 4'hF;
                sem_send_str_byte((n < 10) ? (8'h30 + n) : (8'h41 + n - 10));
            end
            sem_send_str_byte(8'h0D);
            sem_send_str_byte(8'h0A);
        end
    endtask

    initial begin : sem_model_proc
        integer i, w, cidx;
        reg [7:0] cmd_buf [0:15];
        reg [3:0] op4;
        reg [6:0] inj_w;
        reg [4:0] inj_b;

        for (i = 0; i < 93; i = i + 1) cram_frame[i] = 32'h0000_0000;
        cram_frame[22] = 32'hCAFE_BABE;
        cram_frame[25] = 32'h1234_5678;
        cram_frame[46] = 32'hDEAD_BEEF;

        @(negedge rst);
        repeat (10) @(posedge clk);

        sem_status_init = 1'b1;
        repeat (20) @(posedge clk);
        sem_status_init = 1'b0;
        sem_status_obs  = 1'b1;

        fork
            forever begin
                @(posedge clk);
                if (sem_cmd_strobe && !sem_cmd_busy) begin
                    op4 = sem_cmd_code[43:40];
                    sem_cmd_busy <= 1'b1;
                    repeat (3) @(posedge clk);
                    if (op4 == 4'hE && sem_status_obs) begin
                        sem_status_obs <= 1'b0;
                    end else if (op4 == 4'hA && !sem_status_obs) begin
                        sem_status_obs <= 1'b1;
                    end else if (op4 == 4'hC && !sem_status_obs) begin
                        sem_status_inj <= 1'b1;
                        inj_w = sem_cmd_code[11:5];
                        inj_b = sem_cmd_code[4:0];
                        repeat (4) @(posedge clk);
                        if (inj_w == MASKED_WORD) begin
                            // 模拟永久失败
                        end else if (inj_w == FLAKY_WORD) begin
                            flaky_attempts = flaky_attempts + 1;
                            if (flaky_attempts >= 4) begin
                                cram_frame[inj_w] = cram_frame[inj_w] ^ (32'h1 << inj_b);
                            end
                        end else begin
                            cram_frame[inj_w] = cram_frame[inj_w] ^ (32'h1 << inj_b);
                        end
                        sem_status_inj <= 1'b0;
                    end
                    repeat (2) @(posedge clk);
                    sem_cmd_busy <= 1'b0;
                end
            end

            forever begin
                @(posedge clk);
                if (!mon_rxempty && !sem_status_init && !sem_status_obs) begin
                    cidx = 0;
                    while (cidx < 14) begin
                        while (mon_rxempty) @(posedge clk);
                        cmd_buf[cidx] = mon_rxdata;
                        mon_rxread <= 1'b1;
                        @(posedge clk);
                        mon_rxread <= 1'b0;
                        cidx = cidx + 1;
                        @(posedge clk);
                    end
                    for (i = 0; i < 13; i = i + 1) sem_send_str_byte(cmd_buf[i]);
                    sem_send_str_byte(8'h0D);
                    sem_send_str_byte(8'h0A);
                    if (cmd_buf[0] == 8'h51) begin
                        for (w = 0; w < 93; w = w + 1) begin
                            sem_send_hex32(cram_frame[w]);
                        end
                        sem_send_str_byte(8'h49);
                        sem_send_str_byte(8'h3E);
                    end
                end
            end
        join
    end

    // =========================================================================
    // PS AXI-BRAM 读写激励主流程
    // =========================================================================
    task automatic ps_write(input [12:0] addr, input [31:0] data);
        begin
            @(posedge clk);
            bram_en   <= 1'b1;
            bram_we   <= 4'hF;
            bram_addr <= addr;
            bram_din  <= data;
            @(posedge clk);
            bram_en   <= 1'b0;
            bram_we   <= 4'h0;
        end
    endtask

    task automatic ps_read(input [12:0] addr, output [31:0] data);
        begin
            @(posedge clk);
            bram_en   <= 1'b1;
            bram_we   <= 4'h0;
            bram_addr <= addr;
            @(posedge clk);
            bram_en   <= 1'b0;
            @(posedge clk);
            data = bram_dout;
        end
    endtask

    integer err_cnt = 0;
    reg [31:0] rdata, ack_reg, pre_w, post_w, dut_res, gld_res, fail_reg;
    reg        local_toggle = 1'b0;

    task automatic ps_run_cmd(input [7:0] opcode, input [31:0] target_lfa);
        begin
            ps_write(13'h0000, target_lfa);
            ps_write(13'h0004, {24'd0, opcode});
            local_toggle = ~local_toggle;
            ps_write(13'h000C, {31'd0, local_toggle});

            ps_read(13'h0014, ack_reg);
            while (ack_reg[0] !== local_toggle) begin
                ps_read(13'h0014, ack_reg);
            end
            ps_read(13'h001C, pre_w);
            ps_read(13'h0020, post_w);
            ps_read(13'h0030, dut_res);
            ps_read(13'h0034, gld_res);
            ps_read(13'h0038, fail_reg);
        end
    endtask

    initial begin
        repeat (5) @(posedge clk);
        rst = 1'b0;

        // 1. 等待 SEM 初始化并自动切入 IDLE
        ps_read(13'h0008, rdata);
        while (rdata[0] !== 1'b1) ps_read(13'h0008, rdata);
        $display("[PASS] Step 1: SEM Init + Auto-IDLE ready (0x0008=0x%08X)", rdata);

        // 配置加法器测试输入: 100 + 250 = 350, 运行 10 个周期
        ps_write(13'h0024, 32'd100);
        ps_write(13'h0028, 32'd250);
        ps_write(13'h002C, 32'd10);

        // 2. 用例 A: Word 22 Bit 0 一次注错成功 (Silent: DUT=350, Golden=350, fail_count=0)
        ps_run_cmd(8'hC0, {20'h051A0, 7'd22, 5'd0});
        if (ack_reg[3:1] !== 3'd0 || fail_reg !== 32'd0 || dut_res !== 32'd350 || gld_res !== 32'd350 || ack_reg[10] !== 1'b0) begin
            $display("[FAIL] Step 2 Silent Inject+Run: err=%0d fail=%0d dut=%0d gld=%0d mis=%b",
                     ack_reg[3:1], fail_reg, dut_res, gld_res, ack_reg[10]);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 2: Inject+Run (Silent) OK! pre=0x%08X post=0x%08X fail=%0d dut=%0d gld=%0d mis=%b",
                     pre_w, post_w, fail_reg, dut_res, gld_res, ack_reg[10]);
        end

        // 3. 用例 B: Word 22 Bit 1 注错成功 (触发逻辑故障: DUT=351, Golden=350, mismatch=1)
        ps_run_cmd(8'hC0, {20'h051A0, 7'd22, 5'd1});
        if (ack_reg[3:1] !== 3'd0 || fail_reg !== 32'd0 || dut_res !== 32'd351 || gld_res !== 32'd350 || ack_reg[10] !== 1'b1) begin
            $display("[FAIL] Step 3 Faulted Inject+Run: err=%0d fail=%0d dut=%0d gld=%0d mis=%b",
                     ack_reg[3:1], fail_reg, dut_res, gld_res, ack_reg[10]);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 3: Inject+Run (Mismatch detected!) fail=%0d dut=%0d gld=%0d mis=%b",
                     fail_reg, dut_res, gld_res, ack_reg[10]);
        end

        // 4. 用例 C: 恢复 Word 22 Bit 1 (8'hC1 仅恢复校验，不跑 DUT)
        ps_run_cmd(8'hC1, {20'h051A0, 7'd22, 5'd1});
        if (ack_reg[3:1] !== 3'd0 || post_w !== 32'hCAFE_BABF) begin
            $display("[FAIL] Step 4 Recover Bit 1: err=%0d post=0x%08X", ack_reg[3:1], post_w);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 4: Recover Bit 1 OK (post=0x%08X)", post_w);
        end

        // 5. 用例 D: Word 25 Bit 0 (前 3 次未翻转，第 4 次成功并跑 DUT/Golden，验证 fail_count=3)
        ps_run_cmd(8'hC0, {20'h051A0, 7'd25, 5'd0});
        if (ack_reg[3:1] !== 3'd0 || fail_reg !== 32'd3 || ack_reg[9:6] !== 4'd3 ||
            post_w !== 32'h1234_5679 || dut_res !== 32'd350 || gld_res !== 32'd350) begin
            $display("[FAIL] Step 5 Flaky Retry: err=%0d fail=%0d post=0x%08X dut=%0d gld=%0d",
                     ack_reg[3:1], fail_reg, post_w, dut_res, gld_res);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 5: Retry-until-success verified! fail_count=%0d post=0x%08X dut=%0d gld=%0d",
                     fail_reg, post_w, dut_res, gld_res);
        end

        // 6. 用例 E: Word 46 Bit 0 (永久失败 > 10 次 -> 中止不跑 DUT，上报 err_code=3 & fail_count=11)
        ps_run_cmd(8'hC0, {20'h051A0, 7'd46, 5'd0});
        if (ack_reg[3:1] !== 3'd3 || fail_reg !== 32'd11 || ack_reg[9:6] !== 4'd11 || pre_w !== post_w) begin
            $display("[FAIL] Step 6 Max-Retry Exceeded: err=%0d fail=%0d pre=0x%08X post=0x%08X",
                     ack_reg[3:1], fail_reg, pre_w, post_w);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 6: Exceeded 10 retries handled! err_code=%0d (NO_FLIP) fail_count=%0d",
                     ack_reg[3:1], fail_reg);
        end

        // 7. 用例 F: 验证在 SEM 处于 IDLE 且 PS_REG_TOGGLE==1 时执行 soft_reset 不死锁且不重触发
        ps_write(13'h0018, 32'd1);
        repeat (2) @(posedge clk);
        ps_write(13'h0018, 32'd0);
        local_toggle = 1'b0;
        repeat (20) @(posedge clk);

        ps_read(13'h0008, rdata);
        ps_read(13'h000C, ack_reg); // 临时复用变量读取 0x000C
        ps_read(13'h0010, pre_w);   // 临时读取 fsm_state
        ps_read(13'h0014, post_w);  // 临时读取 fsm_ack_status
        if (rdata[0] !== 1'b1 || pre_w[3:0] !== 4'd3 || ack_reg[0] !== 1'b0 || post_w[0] !== 1'b0) begin
            $display("[FAIL] Step 7 SoftReset-in-IDLE: reg08=0x%08X state=%0d reg0C=0x%08X reg14=0x%08X",
                     rdata, pre_w[3:0], ack_reg, post_w);
            err_cnt = err_cnt + 1;
        end else begin
            // 软复位恢复后再次下发 Q 指令确认通道畅通
            ps_run_cmd(8'h51, {20'h051A0, 7'd22, 5'd0});
            if (ack_reg[3:1] !== 3'd0 || pre_w !== 32'hCAFE_BABF) begin
                $display("[FAIL] Step 7 Post-SoftReset Q Readback: err=%0d pre=0x%08X", ack_reg[3:1], pre_w);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] Step 7: SoftReset-in-IDLE recovered cleanly & Q OK (pre=0x%08X)", pre_w);
            end
        end

        // 8. 用例 G: 切回 Observation 模式 (8'hA0)，并再测 Observation 态下的 soft_reset 自动归 IDLE
        ps_run_cmd(8'hA0, 32'd0);
        ps_read(13'h0008, rdata);
        if (ack_reg[3:1] !== 3'd0 || rdata[3] !== 1'b1) begin
            $display("[FAIL] Step 8 Enter Obs: err=%0d reg08=0x%08X", ack_reg[3:1], rdata);
            err_cnt = err_cnt + 1;
        end else begin
            ps_write(13'h0018, 32'd1);
            repeat (2) @(posedge clk);
            ps_write(13'h0018, 32'd0);
            local_toggle = 1'b0;
            ps_read(13'h0008, rdata);
            while (rdata[0] !== 1'b1) ps_read(13'h0008, rdata);
            if (rdata[3] !== 1'b0) begin
                $display("[FAIL] Step 8 SoftReset-in-Obs did not return to IDLE: 0x0008=0x%08X", rdata);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] Step 8: Obs verified & SoftReset-in-Obs auto-returned to IDLE (0x0008=0x%08X)", rdata);
            end
        end

        if (err_cnt == 0) begin
            $display("=== ALL tb_fault_inj_system (WITH DUT & RETRY) TESTS PASSED ===");
        end else begin
            $display("=== tb_fault_inj_system FAILED with %0d errors ===", err_cnt);
            $fatal(1);
        end
        $finish;
    end

endmodule
