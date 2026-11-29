`timescale 1 ns / 1 ps

module tb_sem_query_ctrl;

    reg         clk = 1'b0;
    reg         rst = 1'b1;

    reg         req_toggle = 1'b0;
    reg  [31:0] lfa = 32'd0;
    wire        ack_toggle;
    wire [31:0] word_data;
    wire        bit_val;
    wire        timeout;

    reg  [ 7:0] mon_txdata = 8'd0;
    reg         mon_txwrite = 1'b0;
    wire        mon_txfull;
    wire [ 7:0] mon_rxdata;
    reg         mon_rxread = 1'b0;
    wire        mon_rxempty;

    integer     err_cnt = 0;

    // 100 MHz 时钟
    always #5 clk = ~clk;

    sem_query_ctrl #(
        .TIMEOUT_CYCLES(32'd2000)
    ) dut (
        .clk          (clk),
        .rst          (rst),
        .i_req_toggle (req_toggle),
        .i_lfa        (lfa),
        .o_ack_toggle (ack_toggle),
        .o_word_data  (word_data),
        .o_bit_val    (bit_val),
        .o_timeout    (timeout),
        .i_mon_txdata (mon_txdata),
        .i_mon_txwrite(mon_txwrite),
        .o_mon_txfull (mon_txfull),
        .o_mon_rxdata (mon_rxdata),
        .i_mon_rxread (mon_rxread),
        .o_mon_rxempty(mon_rxempty)
    );

    // 辅助任务：发送单字节到 DUT 的 monitor_tx 接口
    task automatic send_tx_byte(input [7:0] b);
        begin
            @(posedge clk);
            while (mon_txfull) @(posedge clk);
            mon_txdata  <= b;
            mon_txwrite <= 1'b1;
            @(posedge clk);
            mon_txwrite <= 1'b0;
        end
    endtask

    // 辅助任务：发送 32-bit Hex 行 + CRLF (可选小写测试)
    task automatic send_hex_line(input [31:0] val, input integer use_lower);
        integer k;
        reg [3:0] nib;
        reg [7:0] ch;
        begin
            for (k = 7; k >= 0; k = k - 1) begin
                nib = (val >> (k * 4)) & 4'hF;
                if (nib < 10)
                    ch = 8'h30 + nib;
                else if (use_lower)
                    ch = 8'h61 + (nib - 10);
                else
                    ch = 8'h41 + (nib - 10);
                send_tx_byte(ch);
            end
            send_tx_byte(8'h0D);
            send_tx_byte(8'h0A);
        end
    endtask

    // 辅助任务：接收来自 DUT 的 14 字节 "Q ..." 命令并回显 + 发送 93 行响应
    task automatic sem_mock_respond_q(
        input [8*14-1:0] expected_cmd,
        input [ 6:0]     special_word,
        input [31:0]     special_val,
        input integer    inject_stale_crlf,
        input integer    use_lower_hex
    );
        reg [7:0] rx_buf [0:13];
        integer idx;
        integer w;
        reg [7:0] exp_ch;
        begin
            // 可选：在命令回显前先吐出旧的残留换行噪声，验证 echo_seen_q 过滤能力
            if (inject_stale_crlf) begin
                send_tx_byte(8'h0D);
                send_tx_byte(8'h0A);
            end

            // 从 DUT 读取 14 个字节 (FWFT 协议)
            for (idx = 0; idx < 14; idx = idx + 1) begin
                @(posedge clk);
                while (mon_rxempty) @(posedge clk);
                rx_buf[idx] = mon_rxdata;
                mon_rxread <= 1'b1;
                @(posedge clk);
                mon_rxread <= 1'b0;

                exp_ch = expected_cmd >> ((13 - idx) * 8);
                if (rx_buf[idx] !== exp_ch) begin
                    $display("[FAIL] Byte %0d mismatch: got 0x%02X ('%c'), exp 0x%02X ('%c')",
                             idx, rx_buf[idx], rx_buf[idx], exp_ch, exp_ch);
                    err_cnt = err_cnt + 1;
                end
            end

            // 回显命令 + \r\n
            for (idx = 0; idx < 13; idx = idx + 1) begin
                send_tx_byte(rx_buf[idx]);
            end
            send_tx_byte(8'h0D);
            send_tx_byte(8'h0A);

            // 输出 93 行 32-bit 数据
            for (w = 0; w < 93; w = w + 1) begin
                if (w == special_word)
                    send_hex_line(special_val, use_lower_hex);
                else
                    send_hex_line(32'h0000_0000, 0);
            end

            // 输出提示符 "I>"
            send_tx_byte(8'h49);
            send_tx_byte(8'h3E);
        end
    endtask

    initial begin
        // 1. 复位阶段检查
        repeat (5) @(posedge clk);
        if (mon_rxempty !== 1'b1 || mon_txfull !== 1'b0) begin
            $display("[FAIL] Reset idle signaling wrong: rxempty=%b txfull=%b", mon_rxempty, mon_txfull);
            err_cnt = err_cnt + 1;
        end
        rst = 1'b0;

        // 模拟 SEM 启动期间对 monitor_rxread 的两次复位读脉冲
        @(posedge clk);
        mon_rxread <= 1'b1;
        @(posedge clk);
        mon_rxread <= 1'b0;
        @(posedge clk);
        mon_rxread <= 1'b1;
        @(posedge clk);
        mon_rxread <= 1'b0;
        if (mon_rxempty !== 1'b1) begin
            $display("[FAIL] monitor_rxempty should stay 1 during boot reset reads");
            err_cnt = err_cnt + 1;
        end

        // 2. 用例 1: Word 0, Bit 3 (val = 0xA5A50008 -> bit3=1)
        lfa        = {20'h051A0, 7'd0, 5'd3}; // 0x051A0003
        req_toggle = ~req_toggle;
        fork
            sem_mock_respond_q({"Q C00051A0003", 8'h0D}, 7'd0, 32'hA5A5_0008, 0, 0);
            begin
                @(posedge clk);
                while (ack_toggle !== req_toggle) @(posedge clk);
            end
        join
        if (timeout !== 1'b0 || word_data !== 32'hA5A5_0008 || bit_val !== 1'b1) begin
            $display("[FAIL] Case 1: timeout=%b word=0x%08X bit=%b", timeout, word_data, bit_val);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Case 1: Word 0 = 0x%08X, Bit 3 = %b", word_data, bit_val);
        end

        // 3. 用例 2: Word 46, Bit 31 (带前置残留噪声 + 小写 Hex)
        lfa        = {20'h0413C, 7'd46, 5'd31}; // 0x0413C5DF
        req_toggle = ~req_toggle;
        fork
            sem_mock_respond_q({"Q C000413C5DF", 8'h0D}, 7'd46, 32'h8000_BEEF, 1, 1);
            begin
                @(posedge clk);
                while (ack_toggle !== req_toggle) @(posedge clk);
            end
        join
        if (timeout !== 1'b0 || word_data !== 32'h8000_BEEF || bit_val !== 1'b1) begin
            $display("[FAIL] Case 2: timeout=%b word=0x%08X bit=%b", timeout, word_data, bit_val);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Case 2: Word 46 = 0x%08X, Bit 31 = %b", word_data, bit_val);
        end

        // 4. 用例 3: Word 92, Bit 0 (最后一字, val = 0x1234567E -> bit0=0)
        lfa        = {20'h0413C, 7'd92, 5'd0}; // 0x0413CB80
        req_toggle = ~req_toggle;
        fork
            sem_mock_respond_q({"Q C000413CB80", 8'h0D}, 7'd92, 32'h1234_567E, 0, 0);
            begin
                @(posedge clk);
                while (ack_toggle !== req_toggle) @(posedge clk);
            end
        join
        if (timeout !== 1'b0 || word_data !== 32'h1234_567E || bit_val !== 1'b0) begin
            $display("[FAIL] Case 3: timeout=%b word=0x%08X bit=%b", timeout, word_data, bit_val);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Case 3: Word 92 = 0x%08X, Bit 0 = %b", word_data, bit_val);
        end

        // 5. 用例 4: 超时保护测试 (SEM 不响应)
        lfa        = 32'h0000_0000;
        req_toggle = ~req_toggle;
        @(posedge clk);
        while (ack_toggle !== req_toggle) @(posedge clk);
        if (timeout !== 1'b1 || mon_rxempty !== 1'b1) begin
            $display("[FAIL] Case 4 timeout test: timeout=%b rxempty=%b", timeout, mon_rxempty);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Case 4: Timeout cleanly detected and rxempty restored to 1");
        end

        if (err_cnt == 0) begin
            $display("=== ALL tb_sem_query_ctrl TESTS PASSED ===");
        end else begin
            $display("=== tb_sem_query_ctrl FAILED with %0d errors ===", err_cnt);
            $fatal(1);
        end
        $finish;
    end

endmodule
