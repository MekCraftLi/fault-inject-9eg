`timescale 1 ps / 1 ps

/**
 * @brief SEM Monitor 接口 Q 指令配置帧回读控制器
 *        在 SEM 处于 IDLE 状态下，通过 monitor_* 并行字节流发送 "Q <11位LFA>\r"
 *        实时解析返回的 93 行 32-bit 十六进制数据，提取目标 word 数据与目标 bit。
 */
module sem_query_ctrl #(
    parameter integer TIMEOUT_CYCLES = 32'd10_000_000  // 默认 100ms @ 100MHz
) (
    input wire clk,
    input wire rst,

    // 与 fault_inj_fsm 的两相翻转握手接口
    input  wire        i_req_toggle,
    input  wire [31:0] i_lfa,         // {SLR[1:0], Frame[17:0], Word[6:0], Bit[4:0]}
    output reg         o_ack_toggle,
    output reg  [31:0] o_word_data,   // 回读提取的目标 32-bit word
    output reg         o_bit_val,     // 回读提取的目标比特值
    output reg         o_timeout,     // 超时或未捕获到目标比特

    // 对接 SEM IP Monitor 接口 (icap_clk 同步域)
    input  wire [ 7:0] i_mon_txdata,
    input  wire        i_mon_txwrite,
    output wire        o_mon_txfull,
    output reg  [ 7:0] o_mon_rxdata,
    input  wire        i_mon_rxread,
    output reg         o_mon_rxempty,

    // 供 ILA 在线抓波调试观测
    output wire [ 2:0] o_dbg_state,
    output wire [ 6:0] o_dbg_word_cnt,
    output wire        o_dbg_echo_seen
);

    localparam Q_IDLE      = 3'd0;
    localparam Q_SEND_CMD  = 3'd1;
    localparam Q_WAIT_ECHO = 3'd2;
    localparam Q_RECV_DATA = 3'd3;
    localparam Q_DONE      = 3'd4;

    reg [ 2:0] state;
    reg [31:0] lfa_latched;
    reg [ 3:0] tx_idx;
    reg [ 6:0] word_cnt;
    reg [31:0] word_shift;
    reg [ 7:0] prev_char;
    reg        echo_seen_q;
    reg        bit_captured;
    reg        rx_drain_cr;
    reg        hex_seen;
    reg [31:0] timeout_cnt;

    wire        has_new_req = (i_req_toggle != o_ack_toggle);
    wire [43:0] cmd44       = {12'hC00, lfa_latched};
    wire [ 6:0] target_word = lfa_latched[11:5];
    wire [ 4:0] target_bit  = lfa_latched[4:0];

    assign o_dbg_state     = state;
    assign o_dbg_word_cnt  = word_cnt;
    assign o_dbg_echo_seen = echo_seen_q;

    // 全速接收，绝不反压阻塞 SEM
    assign o_mon_txfull = 1'b0;

    // 4-bit 转大写 ASCII Hex
    function [7:0] nib_to_ascii;
        input [3:0] nib;
        begin
            if (nib < 4'd10)
                nib_to_ascii = 8'h30 + {4'd0, nib};         // '0'..'9'
            else
                nib_to_ascii = 8'h41 + {4'd0, nib - 4'd10}; // 'A'..'F'
        end
    endfunction

    // 判断是否为合法 Hex ASCII 字符
    function is_hex_ascii;
        input [7:0] ch;
        begin
            is_hex_ascii = ((ch >= 8'h30 && ch <= 8'h39) ||
                            (ch >= 8'h41 && ch <= 8'h46) ||
                            (ch >= 8'h61 && ch <= 8'h66));
        end
    endfunction

    // ASCII Hex 转 4-bit
    function [3:0] ascii_to_nib;
        input [7:0] ch;
        begin
            if (ch >= 8'h30 && ch <= 8'h39)
                ascii_to_nib = ch[3:0];
            else
                ascii_to_nib = ch[3:0] + 4'd9;
        end
    endfunction

    // 根据发送索引生成当前待发送字节: "Q C00xxxxxxxx\r" (共 14 字节)
    function [7:0] get_cmd_byte;
        input [ 3:0] idx;
        input [43:0] code;
        begin
            case (idx)
                4'd0:    get_cmd_byte = 8'h51; // 'Q'
                4'd1:    get_cmd_byte = 8'h20; // ' '
                4'd2:    get_cmd_byte = nib_to_ascii(code[43:40]);
                4'd3:    get_cmd_byte = nib_to_ascii(code[39:36]);
                4'd4:    get_cmd_byte = nib_to_ascii(code[35:32]);
                4'd5:    get_cmd_byte = nib_to_ascii(code[31:28]);
                4'd6:    get_cmd_byte = nib_to_ascii(code[27:24]);
                4'd7:    get_cmd_byte = nib_to_ascii(code[23:20]);
                4'd8:    get_cmd_byte = nib_to_ascii(code[19:16]);
                4'd9:    get_cmd_byte = nib_to_ascii(code[15:12]);
                4'd10:   get_cmd_byte = nib_to_ascii(code[11:8]);
                4'd11:   get_cmd_byte = nib_to_ascii(code[7:4]);
                4'd12:   get_cmd_byte = nib_to_ascii(code[3:0]);
                4'd13:   get_cmd_byte = 8'h0D; // '\r' (CR)
                default: get_cmd_byte = 8'h0D;
            endcase
        end
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            state         <= Q_IDLE;
            lfa_latched   <= 32'd0;
            tx_idx        <= 4'd0;
            word_cnt      <= 7'd0;
            word_shift    <= 32'd0;
            prev_char     <= 8'd0;
            echo_seen_q   <= 1'b0;
            bit_captured  <= 1'b0;
            rx_drain_cr   <= 1'b0;
            hex_seen      <= 1'b0;
            timeout_cnt   <= 32'd0;
            o_ack_toggle  <= 1'b0;
            o_word_data   <= 32'd0;
            o_bit_val     <= 1'b0;
            o_timeout     <= 1'b0;
            o_mon_rxdata  <= 8'd0;
            o_mon_rxempty <= 1'b1; // 上电/复位期间必须保持 empty=1
        end else begin
            case (state)
                Q_IDLE: begin
                    o_mon_rxempty <= 1'b1;
                    rx_drain_cr   <= 1'b0;
                    hex_seen      <= 1'b0;
                    timeout_cnt   <= 32'd0;
                    if (has_new_req) begin
                        lfa_latched   <= i_lfa;
                        tx_idx        <= 4'd0;
                        word_cnt      <= 7'd0;
                        word_shift    <= 32'd0;
                        prev_char     <= 8'd0;
                        echo_seen_q   <= 1'b0;
                        bit_captured  <= 1'b0;
                        rx_drain_cr   <= 1'b0;
                        hex_seen      <= 1'b0;
                        o_timeout     <= 1'b0;
                        // FWFT: 提前摆好第 0 字节 'Q' 并拉低 empty
                        o_mon_rxdata  <= 8'h51;
                        o_mon_rxempty <= 1'b0;
                        state         <= Q_SEND_CMD;
                    end
                end

                Q_SEND_CMD: begin
                    // 发送过程中若 SEM 已提前回显 'Q'，先记下标志
                    if (i_mon_txwrite && (tx_idx >= 4'd1) && (i_mon_txdata == 8'h51)) begin
                        echo_seen_q <= 1'b1;
                    end

                    if (i_mon_rxread && !o_mon_rxempty) begin
                        timeout_cnt <= 32'd0;
                        if (tx_idx >= 4'd12) begin
                            // 实测 UltraScale+ SEM 收到第 11 位 Hex (tx_idx==12) 即立即回显 \r 并开始吐出 93 行数据；
                            // 同时将第 14 字节 '\r' 挂在 rxdata 上待其返回 I> 后取走，不阻塞进入 Q_WAIT_ECHO
                            tx_idx        <= 4'd13;
                            o_mon_rxdata  <= 8'h0D;
                            o_mon_rxempty <= 1'b0;
                            rx_drain_cr   <= 1'b1;
                            state         <= Q_WAIT_ECHO;
                        end else begin
                            tx_idx       <= tx_idx + 4'd1;
                            o_mon_rxdata <= get_cmd_byte(tx_idx + 4'd1, cmd44);
                        end
                    end else if (timeout_cnt >= TIMEOUT_CYCLES) begin
                        o_mon_rxempty <= 1'b1;
                        rx_drain_cr   <= 1'b0;
                        o_timeout     <= 1'b1;
                        o_ack_toggle  <= i_req_toggle;
                        state         <= Q_IDLE;
                    end else begin
                        timeout_cnt <= timeout_cnt + 32'd1;
                    end
                end

                Q_WAIT_ECHO: begin
                    if (rx_drain_cr && !o_mon_rxempty && i_mon_rxread) begin
                        o_mon_rxempty <= 1'b1;
                        rx_drain_cr   <= 1'b0;
                    end

                    // 确认看到 'Q' 的回显后，兼容真实 SEM 的 '\r' (0x0D) 与仿真测试台的 '\n' (0x0A)
                    if (i_mon_txwrite) begin
                        timeout_cnt <= 32'd0;
                        if (i_mon_txdata == 8'h51) begin
                            echo_seen_q <= 1'b1;
                        end else if (echo_seen_q && (i_mon_txdata == 8'h0D || i_mon_txdata == 8'h0A)) begin
                            word_cnt   <= 7'd0;
                            word_shift <= 32'd0;
                            prev_char  <= 8'd0;
                            hex_seen   <= 1'b0;
                            state      <= Q_RECV_DATA;
                        end
                    end else if (timeout_cnt >= TIMEOUT_CYCLES) begin
                        o_mon_rxempty <= 1'b1;
                        rx_drain_cr   <= 1'b0;
                        o_timeout     <= 1'b1;
                        o_ack_toggle  <= i_req_toggle;
                        state         <= Q_IDLE;
                    end else begin
                        timeout_cnt <= timeout_cnt + 32'd1;
                    end
                end

                Q_RECV_DATA: begin
                    if (rx_drain_cr && !o_mon_rxempty && i_mon_rxread) begin
                        o_mon_rxempty <= 1'b1;
                        rx_drain_cr   <= 1'b0;
                    end

                    if (i_mon_txwrite) begin
                        timeout_cnt <= 32'd0;
                        prev_char   <= i_mon_txdata;

                        // 检测到结尾提示符 "I>" 表示 93 行全部输出完毕
                        if (prev_char == 8'h49 && i_mon_txdata == 8'h3E) begin
                            timeout_cnt <= 32'd0;
                            state       <= Q_DONE;
                        end else if (i_mon_txdata == 8'h0D || i_mon_txdata == 8'h0A) begin
                            // 仅当本行确实收到 Hex 字符时才算作一个 32-bit word，兼容单 \r 和 \r\n
                            if (hex_seen) begin
                                if (word_cnt == target_word) begin
                                    o_word_data  <= word_shift;
                                    o_bit_val    <= word_shift[target_bit];
                                    bit_captured <= 1'b1;
                                end
                                word_cnt   <= word_cnt + 7'd1;
                                word_shift <= 32'd0;
                                hex_seen   <= 1'b0;
                            end
                        end else if (is_hex_ascii(i_mon_txdata)) begin
                            word_shift <= {word_shift[27:0], ascii_to_nib(i_mon_txdata)};
                            hex_seen   <= 1'b1;
                        end
                    end else if (timeout_cnt >= TIMEOUT_CYCLES) begin
                        o_mon_rxempty <= 1'b1;
                        rx_drain_cr   <= 1'b0;
                        o_timeout     <= 1'b1;
                        o_ack_toggle  <= i_req_toggle;
                        state         <= Q_IDLE;
                    end else begin
                        timeout_cnt <= timeout_cnt + 32'd1;
                    end
                end

                Q_DONE: begin
                    if (rx_drain_cr && !o_mon_rxempty && i_mon_rxread) begin
                        o_mon_rxempty <= 1'b1;
                        rx_drain_cr   <= 1'b0;
                    end

                    // 若第 14 字节 '\r' 已取走 (或等待超过 10us 自动放弃) 则结束本轮 Q 查询
                    if (!rx_drain_cr || i_mon_rxread || (timeout_cnt >= 32'd1000)) begin
                        o_mon_rxempty <= 1'b1;
                        rx_drain_cr   <= 1'b0;
                        if (!bit_captured) begin
                            o_timeout <= 1'b1; // 未成功捕获目标 word，置异常标志
                        end
                        o_ack_toggle <= i_req_toggle;
                        state        <= Q_IDLE;
                    end else begin
                        timeout_cnt <= timeout_cnt + 32'd1;
                    end
                end

                default: begin
                    state         <= Q_IDLE;
                    o_mon_rxempty <= 1'b1;
                end
            endcase
        end
    end

endmodule
