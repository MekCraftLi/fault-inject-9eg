`timescale 1 ns / 1 ps

/**
 * @brief RRC 匹配滤波器通道、BRAM 多样本接口、同步复位与黄金对拍仿真测试平台
 *        1) 核对 Test Vector Set 0 (Clean BPSK Zero-ISI) 与 MATLAB 逐拍 1:1 完全一致；
 *        2) 连续切换 Set 1 (AWGN 6dB) 运行，验证 BUFGCE 门控下 syncReset 彻底清零无残留；
 *        3) 注入微弱 LSB 偏差与符号翻转故障，验证 mismatch_cnt / max_abs_err / sym_err_cnt 统计准确。
 */
module tb_rrc_dut;

    reg clk = 1'b0;
    reg rst = 1'b1;
    always #5 clk = ~clk;

    reg         bram_en   = 1'b0;
    reg  [ 3:0] bram_we   = 4'h0;
    reg  [12:0] bram_addr = 13'd0;
    reg  [31:0] bram_din  = 32'd0;
    wire [31:0] bram_dout;

    wire [31:0] bram_sem_addr;
    wire [ 7:0] bram_sem_opcode;
    wire [43:0] bram_sem_command_code;
    wire [31:0] param1, param2, exec_cycles_cfg;
    wire        ps_req_toggle, soft_reset;
    wire        sys_rst = rst | soft_reset;

    wire        fsm_sem_init_done;
    wire [ 3:0] fsm_state;
    wire        fsm_ack_toggle;
    wire [ 2:0] fsm_err_code;
    wire [31:0] fsm_pre_word, fsm_post_word;
    wire        fsm_pre_bit, fsm_post_bit;
    wire [ 3:0] fsm_fail_count;
    wire [31:0] fsm_dut_result, fsm_golden_result;
    wire        fsm_dut_mismatch;

    wire        cmd_req_toggle, cmd_ack_toggle, cmd_timeout, sem_cmd_strobe;
    wire [ 7:0] cmd_opcode;
    wire [31:0] cmd_lfa;
    wire [43:0] sem_cmd_code;

    wire        qry_req_toggle, qry_ack_toggle, qry_bit_val, qry_timeout;
    wire [31:0] qry_lfa, qry_word_data;

    wire        dut_req_toggle, dut_ack_toggle, runner_mismatch, runner_timeout;
    wire [31:0] runner_dut_result, runner_golden_result;
    wire        algo_run_rst_n, algo_run_clk_en;
    wire [31:0] eff_cycles;

    wire        dut_clk, dut_finish;
    wire        dut_sync_rst, dut_valid_in, dut_valid_out;
    wire signed [15:0] dut_data_in;
    wire signed [32:0] dut_data_out_raw;

    wire        golden_clk, golden_finish;
    wire        gld_sync_rst, gld_valid_in, gld_valid_out;
    wire signed [15:0] gld_data_in;
    wire signed [32:0] gld_data_out_raw;

    wire        rrc_cmp_done, rrc_any_mismatch;
    wire [ 7:0] rrc_sample_len, rrc_flush_len, rrc_sym_offset, rrc_sym_step, rrc_num_syms;
    wire [ 6:0] rrc_dut_stim_idx, rrc_gld_stim_idx;
    wire signed [15:0] rrc_dut_stim_sample, rrc_gld_stim_sample;
    wire [15:0] rrc_mismatch_cnt, rrc_first_err_idx, rrc_sym_err_cnt;
    wire [ 7:0] rrc_dut_valid_cnt, rrc_gld_valid_cnt;
    wire [31:0] rrc_max_abs_err;
    wire [ 6:0] rrc_ps_out_rd_addr;
    wire signed [31:0] rrc_ps_dut_out_rdata, rrc_ps_gld_out_rdata;

    reg inject_lsb_fault = 1'b0;
    reg inject_msb_fault = 1'b0;
    wire signed [32:0] dut_data_out_faulted = inject_msb_fault ? (dut_data_out_raw ^ 33'sh10000_0000) :
                                              inject_lsb_fault ? (dut_data_out_raw ^ 33'sh00000_0010) :
                                              dut_data_out_raw;

    reg sem_status_init = 1'b1;
    reg sem_status_obs  = 1'b1;
    reg sem_status_inj  = 1'b0;
    reg sem_cmd_busy    = 1'b0;

    wire [31:0] runner_dut_result_raw;
    wire [31:0] runner_gld_result_raw;

    wire [7:0] mon_rxdata;
    wire       mon_rxempty, mon_txfull;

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
        .sem_status_classification(1'b0),
        .sem_init_done            (fsm_sem_init_done),
        .dut_param1               (param1),
        .dut_param2               (param2),
        .dut_exec_cycles          (exec_cycles_cfg),
        .rrc_sample_len           (rrc_sample_len),
        .rrc_flush_len            (rrc_flush_len),
        .rrc_sym_offset           (rrc_sym_offset),
        .rrc_sym_step             (rrc_sym_step),
        .rrc_num_syms             (rrc_num_syms),
        .rrc_dut_stim_idx         (rrc_dut_stim_idx),
        .rrc_dut_stim_sample      (rrc_dut_stim_sample),
        .rrc_gld_stim_idx         (rrc_gld_stim_idx),
        .rrc_gld_stim_sample      (rrc_gld_stim_sample),
        .rrc_mismatch_cnt         (rrc_mismatch_cnt),
        .rrc_first_err_idx        (rrc_first_err_idx),
        .rrc_dut_valid_cnt        (rrc_dut_valid_cnt),
        .rrc_gld_valid_cnt        (rrc_gld_valid_cnt),
        .rrc_max_abs_err          (rrc_max_abs_err),
        .rrc_sym_err_cnt          (rrc_sym_err_cnt),
        .rrc_ps_out_rd_addr       (rrc_ps_out_rd_addr),
        .rrc_ps_dut_out_rdata     (rrc_ps_dut_out_rdata),
        .rrc_ps_gld_out_rdata     (rrc_ps_gld_out_rdata),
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

    fault_inj_fsm #(.MAX_FAIL_LIMIT(4'd10)) u_fsm (
        .clk             (clk),
        .rst             (rst),
        .i_soft_rst      (soft_reset),
        .i_sem_init      (sem_status_init),
        .i_sem_obs       (sem_status_obs),
        .i_sem_inj       (sem_status_inj),
        .i_sem_busy      (sem_cmd_busy),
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

    sem_cmd_ctrl #(.TIMEOUT_CYCLES(32'd5000)) u_cmd_ctrl (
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

    sem_query_ctrl #(.TIMEOUT_CYCLES(32'd5000)) u_qry_ctrl (
        .clk          (clk),
        .rst          (sys_rst),
        .i_req_toggle (qry_req_toggle),
        .i_lfa        (qry_lfa),
        .o_ack_toggle (qry_ack_toggle),
        .o_word_data  (qry_word_data),
        .o_bit_val    (qry_bit_val),
        .o_timeout    (qry_timeout),
        .i_mon_txdata (8'd0),
        .i_mon_txwrite(1'b0),
        .o_mon_txfull (mon_txfull),
        .o_mon_rxdata (mon_rxdata),
        .i_mon_rxread (1'b0),
        .o_mon_rxempty(mon_rxempty),
        .o_dbg_state  (),
        .o_dbg_word_cnt(),
        .o_dbg_echo_seen()
    );

    dut_runner #(.TIMEOUT_CYCLES(32'd5000)) u_dut_runner (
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
        .i_dut_done      (rrc_cmp_done),
        .i_golden_done   (rrc_cmp_done),
        .i_extra_mismatch(rrc_any_mismatch),
        .i_dut_raw_res   (runner_dut_result_raw),
        .i_golden_raw_res(runner_gld_result_raw)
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

    rrc_mf_csd u_dut (
        .clk       (dut_clk),
        .reset     (~algo_run_rst_n),
        .clk_enable(1'b1),
        .dataIn    (dut_data_in),
        .validIn   (dut_valid_in),
        .syncReset (dut_sync_rst),
        .ce_out    (),
        .dataOut   (dut_data_out_raw),
        .validOut  (dut_valid_out)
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

    rrc_mf_csd u_golden (
        .clk       (golden_clk),
        .reset     (~algo_run_rst_n),
        .clk_enable(1'b1),
        .dataIn    (gld_data_in),
        .validIn   (gld_valid_in),
        .syncReset (gld_sync_rst),
        .ce_out    (),
        .dataOut   (gld_data_out_raw),
        .validOut  (gld_valid_out)
    );

    rrc_dut_channel u_rrc_ch (
        .pl_clk            (clk),
        .sys_rst           (sys_rst),
        .i_algo_rst_n      (algo_run_rst_n),
        .i_algo_clk_en     (algo_run_clk_en),
        .i_dut_fin         (dut_finish),
        .i_golden_fin      (golden_finish),
        .i_sample_len      (rrc_sample_len),
        .i_flush_len       (rrc_flush_len),
        .i_sym_offset      (rrc_sym_offset),
        .i_sym_step        (rrc_sym_step),
        .i_num_syms        (rrc_num_syms),
        .o_dut_stim_idx    (rrc_dut_stim_idx),
        .i_dut_stim_sample (rrc_dut_stim_sample),
        .o_gld_stim_idx    (rrc_gld_stim_idx),
        .i_gld_stim_sample (rrc_gld_stim_sample),
        .dut_clk           (dut_clk),
        .o_dut_sync_rst    (dut_sync_rst),
        .o_dut_valid_in    (dut_valid_in),
        .o_dut_data_in     (dut_data_in),
        .i_dut_valid_out   (dut_valid_out),
        .i_dut_data_out    (dut_data_out_faulted),
        .golden_clk        (golden_clk),
        .o_gld_sync_rst    (gld_sync_rst),
        .o_gld_valid_in    (gld_valid_in),
        .o_gld_data_in     (gld_data_in),
        .i_gld_valid_out   (gld_valid_out),
        .i_gld_data_out    (gld_data_out_raw),
        .o_cmp_done        (rrc_cmp_done),
        .o_any_mismatch    (rrc_any_mismatch),
        .o_dut_rep_word    (runner_dut_result_raw),
        .o_gld_rep_word    (runner_gld_result_raw),
        .o_mismatch_cnt    (rrc_mismatch_cnt),
        .o_first_err_idx   (rrc_first_err_idx),
        .o_dut_valid_cnt   (rrc_dut_valid_cnt),
        .o_gld_valid_cnt   (rrc_gld_valid_cnt),
        .o_max_abs_err     (rrc_max_abs_err),
        .o_sym_err_cnt     (rrc_sym_err_cnt),
        .i_ps_out_rd_addr  (rrc_ps_out_rd_addr),
        .o_ps_dut_out_rdata(rrc_ps_dut_out_rdata),
        .o_ps_gld_out_rdata(rrc_ps_gld_out_rdata)
    );

    // 简化 SEM 行为模型: 仅响应初始化与 0xE0 Idle / 0xA0 Obs 命令 (含 busy 脉冲)
    reg [1:0] sem_busy_cnt = 2'd0;
    reg [7:0] sem_pending_op = 8'd0;
    always @(posedge clk) begin
        if (rst) begin
            sem_cmd_busy   <= 1'b0;
            sem_busy_cnt   <= 2'd0;
            sem_pending_op <= 8'd0;
        end else if (sem_cmd_strobe) begin
            sem_cmd_busy   <= 1'b1;
            sem_busy_cnt   <= 2'd2;
            sem_pending_op <= sem_cmd_code[43:36];
        end else if (sem_cmd_busy) begin
            if (sem_busy_cnt == 2'd0) begin
                sem_cmd_busy <= 1'b0;
                if (sem_pending_op == 8'hE0) begin
                    sem_status_obs <= 1'b0;
                    sem_status_inj <= 1'b0;
                end else if (sem_pending_op == 8'hA0) begin
                    sem_status_obs <= 1'b1;
                    sem_status_inj <= 1'b0;
                end
            end else begin
                sem_busy_cnt <= sem_busy_cnt - 2'd1;
            end
        end
    end

    task automatic bram_write(input [12:0] a, input [31:0] d);
        begin
            @(posedge clk);
            bram_en   <= 1'b1;
            bram_we   <= 4'hF;
            bram_addr <= a;
            bram_din  <= d;
            @(posedge clk);
            bram_en   <= 1'b0;
            bram_we   <= 4'h0;
        end
    endtask

    task automatic bram_read(input [12:0] a, output [31:0] d);
        begin
            @(posedge clk);
            bram_en   <= 1'b1;
            bram_we   <= 4'h0;
            bram_addr <= a;
            @(posedge clk); // 1 拍同步读延迟
            bram_en   <= 1'b0;
            @(posedge clk);
            d = bram_dout;
        end
    endtask

    reg cur_toggle = 1'b0;
    task automatic run_d0_and_wait;
        reg [31:0] ack_w;
        integer guard;
        begin
            bram_write(13'H0004, 32'h0000_00D0);
            cur_toggle = ~cur_toggle;
            bram_write(13'H000C, {31'd0, cur_toggle});
            guard = 0;
            ack_w = 32'd0;
            while (guard < 2000) begin
                bram_read(13'H0014, ack_w);
                if (ack_w[0] == cur_toggle) guard = 99999;
                else guard = guard + 1;
            end
            if (guard < 99999) begin
                $display("FAIL: 0xD0 timeout!");
                $finish;
            end
        end
    endtask

    // MATLAB R2026a Set 0 & Set 1 测试输入及黄金样本
    reg signed [15:0] stim_set0 [0:63];
    reg signed [31:0] gld_set0  [0:95];
    reg signed [15:0] stim_set1 [0:63];
    reg signed [31:0] gld_set1  [0:95];

    integer k, errs;
    reg [31:0] r_ack, r_mis, r_info, r_max, r_sym, r_val;

    initial begin
        // 初始化 Set 0 激励 (64) 与黄金样本 (96)
        stim_set0[0]=-208; stim_set0[1]=-121; stim_set0[2]=210; stim_set0[3]=536; stim_set0[4]=677; stim_set0[5]=-60; stim_set0[6]=-1317; stim_set0[7]=-2081;
        stim_set0[8]=-1370; stim_set0[9]=1755; stim_set0[10]=6298; stim_set0[11]=9924; stim_set0[12]=9931; stim_set0[13]=5846; stim_set0[14]=-897; stim_set0[15]=-7157;
        stim_set0[16]=-9689; stim_set0[17]=-7753; stim_set0[18]=-2425; stim_set0[19]=3886; stim_set0[20]=9186; stim_set0[21]=11921; stim_set0[22]=12175; stim_set0[23]=10608;
        stim_set0[24]=7625; stim_set0[25]=4127; stim_set0[26]=0; stim_set0[27]=-4126; stim_set0[28]=-7624; stim_set0[29]=-10607; stim_set0[30]=-12175; stim_set0[31]=-11920;
        stim_set0[32]=-9394; stim_set0[33]=-4006; stim_set0[34]=2635; stim_set0[35]=8289; stim_set0[36]=10366; stim_set0[37]=7098; stim_set0[38]=-420; stim_set0[39]=-7926;
        stim_set0[40]=-11093; stim_set0[41]=-8047; stim_set0[42]=-210; stim_set0[43]=7633; stim_set0[44]=11042; stim_set0[45]=8229; stim_set0[46]=1318; stim_set0[47]=-6087;
        stim_set0[48]=-10348; stim_set0[49]=-9923; stim_set0[50]=-6297; stim_set0[51]=-1755; stim_set0[52]=1371; stim_set0[53]=2081; stim_set0[54]=1318; stim_set0[55]=60;
        stim_set0[56]=-676; stim_set0[57]=-535; stim_set0[58]=-210; stim_set0[59]=121; stim_set0[60]=209; stim_set0[61]=0; stim_set0[62]=0; stim_set0[63]=0;

        gld_set0[0]=43368; gld_set0[1]=50396; gld_set0[2]=-72824; gld_set0[3]=-273960; gld_set0[4]=-324050; gld_set0[5]=136628;
        gld_set0[6]=1061593; gld_set0[7]=1611488; gld_set0[8]=547348; gld_set0[9]=-2679789; gld_set0[10]=-6497900; gld_set0[11]=-7161536;
        gld_set0[12]=-1054007; gld_set0[13]=11233360; gld_set0[14]=22530570; gld_set0[15]=21550845; gld_set0[16]=653072; gld_set0[17]=-35011098;
        gld_set0[18]=-64518826; gld_set0[19]=-59246710; gld_set0[20]=-156397; gld_set0[21]=105559227; gld_set0[22]=220009753; gld_set0[23]=288688567;
        gld_set0[24]=267969605; gld_set0[25]=150958131; gld_set0[26]=-23427208; gld_set0[27]=-185774162; gld_set0[28]=-267986330; gld_set0[29]=-234579100;
        gld_set0[30]=-97633052; gld_set0[31]=91947015; gld_set0[32]=269579344; gld_set0[33]=384062536; gld_set0[34]=413880774; gld_set0[35]=366622140;
        gld_set0[36]=266404380; gld_set0[37]=138700505; gld_set0[38]=1074263; gld_set0[39]=-136927256; gld_set0[40]=-266199414; gld_set0[41]=-369602400;
        gld_set0[42]=-420356806; gld_set0[43]=-390881026; gld_set0[44]=-270338436; gld_set0[45]=-80941036; gld_set0[46]=119255184; gld_set0[47]=255073642;
        gld_set0[48]=268749396; gld_set0[49]=153181996; gld_set0[50]=-36701957; gld_set0[51]=-206249869; gld_set0[52]=-267976601; gld_set0[53]=-188785890;
        gld_set0[54]=-9811817; gld_set0[55]=174820998; gld_set0[56]=268478920; gld_set0[57]=223525022; gld_set0[58]=64539885; gld_set0[59]=-129226527;
        gld_set0[60]=-268938101; gld_set0[61]=-301897186; gld_set0[62]=-232696736; gld_set0[63]=-111104557; gld_set0[64]=1093516; gld_set0[65]=62486826;
        gld_set0[66]=66660691; gld_set0[67]=35303821; gld_set0[68]=-1281563; gld_set0[69]=-22080260; gld_set0[70]=-22659754; gld_set0[71]=-11119119;
        gld_set0[72]=1150379; gld_set0[73]=7167163; gld_set0[74]=6500696; gld_set0[75]=2680610; gld_set0[76]=-547754; gld_set0[77]=-1612152;
        gld_set0[78]=-1062164; gld_set0[79]=-136720; gld_set0[80]=324188; gld_set0[81]=274287; gld_set0[82]=73034; gld_set0[83]=-50518;
        gld_set0[84]=-43577; gld_set0[85]=0; gld_set0[86]=0; gld_set0[87]=0; gld_set0[88]=0; gld_set0[89]=0;
        gld_set0[90]=0; gld_set0[91]=0; gld_set0[92]=0; gld_set0[93]=0; gld_set0[94]=0; gld_set0[95]=0;

        stim_set1[0]=-625; stim_set1[1]=5366; stim_set1[2]=2098; stim_set1[3]=1384; stim_set1[4]=-482; stim_set1[5]=3704; stim_set1[6]=-3454; stim_set1[7]=-5238;
        stim_set1[8]=4521; stim_set1[9]=2186; stim_set1[10]=8838; stim_set1[11]=10111; stim_set1[12]=10893; stim_set1[13]=4971; stim_set1[14]=-7436; stim_set1[15]=7132;
        stim_set1[16]=-15586; stim_set1[17]=-9104; stim_set1[18]=2321; stim_set1[19]=1404; stim_set1[20]=5940; stim_set1[21]=10374; stim_set1[22]=5921; stim_set1[23]=15601;
        stim_set1[24]=3845; stim_set1[25]=6845; stim_set1[26]=2802; stim_set1[27]=-6160; stim_set1[28]=-1376; stim_set1[29]=-10034; stim_set1[30]=-12327; stim_set1[31]=-19570;
        stim_set1[32]=-11904; stim_set1[33]=-1019; stim_set1[34]=8043; stim_set1[35]=12868; stim_set1[36]=8626; stim_set1[37]=8824; stim_set1[38]=599; stim_set1[39]=-7156;
        stim_set1[40]=-17296; stim_set1[41]=-18953; stim_set1[42]=3169; stim_set1[43]=8066; stim_set1[44]=10589; stim_set1[45]=8634; stim_set1[46]=-6838; stim_set1[47]=-8091;
        stim_set1[48]=-12265; stim_set1[49]=-18439; stim_set1[50]=-12366; stim_set1[51]=358; stim_set1[52]=-126; stim_set1[53]=1159; stim_set1[54]=932; stim_set1[55]=-996;
        stim_set1[56]=3799; stim_set1[57]=576; stim_set1[58]=-2478; stim_set1[59]=5273; stim_set1[60]=-249; stim_set1[61]=-4187; stim_set1[62]=151; stim_set1[63]=3841;

        gld_set1[0]=130312; gld_set1[1]=-1043186; gld_set1[2]=-1217969; gld_set1[3]=249750; gld_set1[4]=2954606; gld_set1[5]=3324570;
        gld_set1[6]=1614692; gld_set1[7]=-2679148; gld_set1[8]=-9709697; gld_set1[9]=-11690323; gld_set1[10]=-3327963; gld_set1[11]=18935786;
        gld_set1[12]=50296986; gld_set1[13]=79075563; gld_set1[14]=90413891; gld_set1[15]=67002122; gld_set1[16]=19924145; gld_set1[17]=-33066720;
        gld_set1[18]=-62970425; gld_set1[19]=-40698827; gld_set1[20]=40100619; gld_set1[21]=157068039; gld_set1[22]=266414569; gld_set1[23]=314993238;
        gld_set1[24]=276349749; gld_set1[25]=153996767; gld_set1[26]=-9129798; gld_set1[27]=-153348496; gld_set1[28]=-227639024; gld_set1[29]=-205536863;
        gld_set1[30]=-98930726; gld_set1[31]=51855784; gld_set1[32]=197052373; gld_set1[33]=298136533; gld_set1[34]=337022918; gld_set1[35]=322873885;
        gld_set1[36]=271883831; gld_set1[37]=192191468; gld_set1[38]=82351592; gld_set1[39]=-60965533; gld_set1[40]=-223242788; gld_set1[41]=-378747637;
        gld_set1[42]=-473994644; gld_set1[43]=-456957102; gld_set1[44]=-309585812; gld_set1[45]=-62566998; gld_set1[46]=201593143; gld_set1[47]=372174584;
        gld_set1[48]=373736036; gld_set1[49]=200258081; gld_set1[50]=-66837545; gld_set1[51]=-303225565; gld_set1[52]=-394260140; gld_set1[53]=-299631845;
        gld_set1[54]=-79891533; gld_set1[55]=144024998; gld_set1[56]=248671630; gld_set1[57]=181565530; gld_set1[58]=-22826145; gld_set1[59]=-266185932;
        gld_set1[60]=-434701808; gld_set1[61]=-463306348; gld_set1[62]=-360948179; gld_set1[63]=-194970779; gld_set1[64]=-40779306; gld_set1[65]=52514770;
        gld_set1[66]=80389203; gld_set1[67]=68426656; gld_set1[68]=41601901; gld_set1[69]=19769515; gld_set1[70]=8281709; gld_set1[71]=2833107;
        gld_set1[72]=2165008; gld_set1[73]=3384368; gld_set1[74]=6707573; gld_set1[75]=13455179; gld_set1[76]=19767897; gld_set1[77]=19023752;
        gld_set1[78]=12070792; gld_set1[79]=2792889; gld_set1[80]=-4020659; gld_set1[81]=-5087022; gld_set1[82]=-3040352; gld_set1[83]=-70113;
        gld_set1[84]=2647109; gld_set1[85]=1661328; gld_set1[86]=-496245; gld_set1[87]=-800849; gld_set1[88]=0; gld_set1[89]=0;
        gld_set1[90]=0; gld_set1[91]=0; gld_set1[92]=0; gld_set1[93]=0; gld_set1[94]=0; gld_set1[95]=0;

        errs = 0;
        repeat (5) @(posedge clk);
        rst <= 1'b0;
        repeat (5) @(posedge clk);
        sem_status_init <= 1'b0;

        // 等待 FSM 完成自动初始化进入 S_READY_IDLE
        while (fsm_state != 4'd3) @(posedge clk);
        $display("[TB] FSM ready (state=%0d)", fsm_state);

        // 配置参数: flush=32, sample=64; num_syms=10, step=4, offset=24; exec_cycles=114
        bram_write(13'H0100, 32'h0000_2040);
        bram_write(13'H0104, 32'h000A_0418);
        bram_write(13'H002C, 32'd114);

        // ---------------------------------------------------------------------
        // Case 1: Set 0 (Clean BPSK) 1:1 匹配 MATLAB 黄金输出
        // ---------------------------------------------------------------------
        for (k = 0; k < 64; k = k + 1) begin
            bram_write(13'H0200 + (k << 2), {{16{stim_set0[k][15]}}, stim_set0[k]});
        end
        run_d0_and_wait();

        bram_read(13'H0014, r_ack);
        bram_read(13'H0040, r_mis);
        bram_read(13'H0044, r_info);
        $display("[Case 1 Set0] ack=0x%08X mis=%0d dut_cnt=%0d gld_cnt=%0d", r_ack, r_mis, r_info[31:24], r_info[23:16]);
        if (r_mis != 0 || r_ack[10] != 0 || r_info[31:24] != 96 || r_info[23:16] != 96) begin
            $display("FAIL Case 1 summary mismatch!");
            errs = errs + 1;
        end
        for (k = 0; k < 96; k = k + 1) begin
            bram_read(13'H0400 + (k << 2), r_val);
            if ($signed(r_val) !== gld_set0[k]) begin
                $display("FAIL Set0[%0d]: hw=%0d matlab=%0d", k, $signed(r_val), gld_set0[k]);
                errs = errs + 1;
            end
        end

        // ---------------------------------------------------------------------
        // Case 2: 连续切换 Set 1 (AWGN 6dB), 验证 syncReset 清零无历史状态残留
        // ---------------------------------------------------------------------
        for (k = 0; k < 64; k = k + 1) begin
            bram_write(13'H0200 + (k << 2), {{16{stim_set1[k][15]}}, stim_set1[k]});
        end
        run_d0_and_wait();

        bram_read(13'H0040, r_mis);
        bram_read(13'H0044, r_info);
        $display("[Case 2 Set1] mis=%0d dut_cnt=%0d gld_cnt=%0d", r_mis, r_info[31:24], r_info[23:16]);
        if (r_mis != 0 || r_info[31:24] != 96) errs = errs + 1;
        for (k = 0; k < 96; k = k + 1) begin
            bram_read(13'H0400 + (k << 2), r_val);
            if ($signed(r_val) !== gld_set1[k]) begin
                $display("FAIL Set1[%0d]: hw=%0d matlab=%0d", k, $signed(r_val), gld_set1[k]);
                errs = errs + 1;
            end
        end

        // ---------------------------------------------------------------------
        // Case 3: 注入微弱 LSB 偏差 (Tolerable 场景: mis=96, sym_err=0)
        // ---------------------------------------------------------------------
        inject_lsb_fault <= 1'b1;
        run_d0_and_wait();
        inject_lsb_fault <= 1'b0;
        bram_read(13'H0014, r_ack);
        bram_read(13'H0040, r_mis);
        bram_read(13'H0048, r_max);
        bram_read(13'H004C, r_sym);
        $display("[Case 3 LSB] mismatch_bit=%0d mis=%0d max_err=0x%08X sym_err=%0d", r_ack[10], r_mis, r_max, r_sym);
        if (r_ack[10] != 1'b1 || r_mis != 96 || r_max != 32'd8 || r_sym != 0) errs = errs + 1;

        // ---------------------------------------------------------------------
        // Case 4: 注入 MSB 符号位翻转 (Intolerable 场景: sym_err == 10)
        // ---------------------------------------------------------------------
        inject_msb_fault <= 1'b1;
        run_d0_and_wait();
        inject_msb_fault <= 1'b0;
        bram_read(13'H0040, r_mis);
        bram_read(13'H0048, r_max);
        bram_read(13'H004C, r_sym);
        $display("[Case 4 MSB] mis=%0d max_err=0x%08X sym_err=%0d", r_mis, r_max, r_sym);
        if (r_mis == 0 || r_sym != 10) errs = errs + 1;

        if (errs == 0) $display("ALL_RRC_TB_PASSED (4/4)");
        else           $display("RRC_TB_FAILED errs=%0d", errs);
        $finish;
    end

endmodule
