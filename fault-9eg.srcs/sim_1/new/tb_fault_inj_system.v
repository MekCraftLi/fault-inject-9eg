`timescale 1 ns / 1 ps

/**
 * @brief 系统级联合仿真 Testbench:
 *        bram_ctrl + fault_inj_fsm + sem_cmd_ctrl + sem_query_ctrl + PG187 SEM Ultra+ 行为模型
 */
module tb_fault_inj_system;

    reg         clk = 1'b0;
    reg         rst = 1'b1;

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
        .fsm_status               (fsm_state),
        .fsm_ack                  (fsm_ack_toggle),
        .fsm_err_code             (fsm_err_code),
        .qry_pre_bit              (fsm_pre_bit),
        .qry_post_bit             (fsm_post_bit),
        .qry_pre_word             (fsm_pre_word),
        .qry_post_word            (fsm_post_word),
        .ps_req_toggle            (ps_req_toggle),
        .soft_reset               (soft_reset)
    );

    fault_inj_fsm u_fsm (
        .clk             (clk),
        .rst             (sys_rst),
        .i_sem_init      (sem_status_init),
        .i_sem_obs       (sem_status_obs),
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
        .i_mon_txdata (mon_txdata),
        .i_mon_txwrite(mon_txwrite),
        .o_mon_txfull (mon_txfull),
        .o_mon_rxdata (mon_rxdata),
        .i_mon_rxread (mon_rxread),
        .o_mon_rxempty(mon_rxempty)
    );

    // =========================================================================
    // PG187 SEM Ultra+ 行为级模型 (含 93-word CRAM 模拟与 Monitor Q 响应)
    // =========================================================================
    reg [31:0] cram_frame [0:92];
    localparam [6:0] MASKED_WORD = 7'd46; // 模拟 Word 46 被 Masked，写入被丢弃

    function [3:0] ascii2nib(input [7:0] ch);
        begin
            if (ch >= 8'h30 && ch <= 8'h39) ascii2nib = ch[3:0];
            else ascii2nib = ch[3:0] + 4'd9;
        end
    endfunction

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

    // SEM 命令与 Monitor 处理线程
    initial begin : sem_model_proc
        integer i, w, cidx;
        reg [7:0] cmd_buf [0:15];
        reg [3:0] op4;
        reg [6:0] inj_w;
        reg [4:0] inj_b;

        for (i = 0; i < 93; i = i + 1) cram_frame[i] = 32'h0000_0000;
        cram_frame[22] = 32'hCAFE_BABE; // 靶点测试字
        cram_frame[46] = 32'hDEAD_BEEF; // 屏蔽测试字

        // Boot 阶段: 所有 status 保持为 0 (PG187 p.63)
        @(negedge rst);
        repeat (10) @(posedge clk);

        // Initialization 阶段
        sem_status_init = 1'b1;
        repeat (20) @(posedge clk);
        sem_status_init = 1'b0;
        sem_status_obs  = 1'b1; // Mitigation and Testing 模式初始化后进入 OBS

        // 并行监控 Command Interface 和 Monitor RX Interface
        fork
            // 线程 A: Command Interface 处理
            forever begin
                @(posedge clk);
                if (sem_cmd_strobe && !sem_cmd_busy) begin
                    op4 = sem_cmd_code[43:40];
                    sem_cmd_busy <= 1'b1;
                    repeat (3) @(posedge clk);
                    if (op4 == 4'hE && sem_status_obs) begin
                        sem_status_obs <= 1'b0; // Enter Idle
                    end else if (op4 == 4'hA && !sem_status_obs) begin
                        sem_status_obs <= 1'b1; // Enter Observation
                    end else if (op4 == 4'hC && !sem_status_obs) begin
                        sem_status_inj <= 1'b1;
                        inj_w = sem_cmd_code[11:5];
                        inj_b = sem_cmd_code[4:0];
                        repeat (4) @(posedge clk);
                        if (inj_w != MASKED_WORD) begin
                            cram_frame[inj_w] = cram_frame[inj_w] ^ (32'h1 << inj_b);
                        end
                        sem_status_inj <= 1'b0;
                    end
                    repeat (2) @(posedge clk);
                    sem_cmd_busy <= 1'b0;
                end
            end

            // 线程 B: Monitor Interface 处理 (仅响应 Q 命令)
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
                    // 回显 + 返回 93 行 + "I>"
                    for (i = 0; i < 13; i = i + 1) sem_send_str_byte(cmd_buf[i]);
                    sem_send_str_byte(8'h0D);
                    sem_send_str_byte(8'h0A);
                    if (cmd_buf[0] == 8'h51) begin // 'Q'
                        for (w = 0; w < 93; w = w + 1) begin
                            sem_send_hex32(cram_frame[w]);
                        end
                        sem_send_str_byte(8'h49); // 'I'
                        sem_send_str_byte(8'h3E); // '>'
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
            @(posedge clk); // READ_LATENCY = 1
            data = bram_dout;
        end
    endtask

    integer err_cnt = 0;
    reg [31:0] rdata, ack_reg, pre_w, post_w;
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
        end
    endtask

    initial begin
        repeat (5) @(posedge clk);
        rst = 1'b0;

        // 1. 验证 Boot 期间 sem_init_done 必须为 0
        ps_read(13'h0008, rdata);
        if (rdata[0] !== 1'b0) begin
            $display("[FAIL] sem_init_done asserted prematurely during Boot! reg=0x%08X", rdata);
            err_cnt = err_cnt + 1;
        end

        // 2. 等待 PL 报告初始化完成并进入 IDLE (0x0008[0] == 1)
        ps_read(13'h0008, rdata);
        while (rdata[0] !== 1'b1) begin
            ps_read(13'h0008, rdata);
        end
        // 确认此时 SEM 确实已经退出 OBS (bit3=obs, bit4=init)
        if (rdata[4:3] !== 2'b00) begin
            $display("[FAIL] SEM not in IDLE when sem_init_done=1! reg08=0x%08X", rdata);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 1: SEM Init + Auto-IDLE verified (0x0008=0x%08X)", rdata);
        end

        // 3. 测试单次 Q 回读 (0x51) on Word 22, Bit 0 (0xCAFEBABE -> bit0=0)
        ps_run_cmd(8'h51, {20'h051A0, 7'd22, 5'd0});
        if (ack_reg[3:1] !== 3'd0 || pre_w !== 32'hCAFE_BABE || ack_reg[4] !== 1'b0) begin
            $display("[FAIL] Step 2 Query-Only: err=%0d pre=0x%08X pre_bit=%b", ack_reg[3:1], pre_w, ack_reg[4]);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 2: Query-Only Word 22 = 0x%08X, bit0 = %b", pre_w, ack_reg[4]);
        end

        // 4. 测试注错闭环 (0xC0: 注前读 -> 注错 -> 注后读校验) on Word 22, Bit 0
        ps_run_cmd(8'hC0, {20'h051A0, 7'd22, 5'd0});
        if (ack_reg[3:1] !== 3'd0 || pre_w !== 32'hCAFE_BABE || post_w !== 32'hCAFE_BABF || ack_reg[5:4] !== 2'b10) begin
            $display("[FAIL] Step 3 Inject+Verify: err=%0d pre=0x%08X post=0x%08X bits=%b",
                     ack_reg[3:1], pre_w, post_w, ack_reg[5:4]);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 3: Inject verified! 0x%08X -> 0x%08X (bit 0->1)", pre_w, post_w);
        end

        // 5. 测试屏蔽位注错失败检测 (Word 46 被屏蔽不翻转 -> 应报 err_code = 3 ERR_NO_FLIP)
        ps_run_cmd(8'hC0, {20'h051A0, 7'd46, 5'd0});
        if (ack_reg[3:1] !== 3'd3 || pre_w !== 32'hDEAD_BEEF || post_w !== 32'hDEAD_BEEF) begin
            $display("[FAIL] Step 4 Masked No-Flip detect: err=%0d pre=0x%08X post=0x%08X",
                     ack_reg[3:1], pre_w, post_w);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 4: Masked bit detected cleanly (err_code=%0d ERR_NO_FLIP)", ack_reg[3:1]);
        end

        // 6. 测试再次注错翻转恢复 Word 22, Bit 0 (1 -> 0)
        ps_run_cmd(8'hC0, {20'h051A0, 7'd22, 5'd0});
        if (ack_reg[3:1] !== 3'd0 || pre_w !== 32'hCAFE_BABF || post_w !== 32'hCAFE_BABE || ack_reg[5:4] !== 2'b01) begin
            $display("[FAIL] Step 5 Recover+Verify: err=%0d pre=0x%08X post=0x%08X bits=%b",
                     ack_reg[3:1], pre_w, post_w, ack_reg[5:4]);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 5: Recovery verified! 0x%08X -> 0x%08X (bit 1->0)", pre_w, post_w);
        end

        // 7. 测试切回 Observation (0xA0)
        ps_run_cmd(8'hA0, 32'd0);
        ps_read(13'h0008, rdata);
        if (ack_reg[3:1] !== 3'd0 || rdata[3] !== 1'b1) begin
            $display("[FAIL] Step 6 Enter Obs: err=%0d reg08=0x%08X", ack_reg[3:1], rdata);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Step 6: Returned to Observation mode (0x0008=0x%08X)", rdata);
        end

        if (err_cnt == 0) begin
            $display("=== ALL tb_fault_inj_system TESTS PASSED ===");
        end else begin
            $display("=== tb_fault_inj_system FAILED with %0d errors ===", err_cnt);
            $fatal(1);
        end
        $finish;
    end

endmodule
