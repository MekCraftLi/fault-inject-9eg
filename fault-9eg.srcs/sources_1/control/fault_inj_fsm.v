`timescale 1 ps / 1 ps

/**
 * @brief 故障注入顶层编排状态机 (Orchestrator FSM)
 *        1. 等待 SEM 初始化完成并自动发 0xE0 切入 IDLE；
 *        2. 响应 PS 两相翻转请求 (i_ps_req_toggle != o_pl_ack_toggle):
 *           - 8'h51 ('Q'): 单次配置帧回读，返回目标字/位；
 *           - 8'hC0      : 注前 Q 回读 -> N 注错 -> 注后 Q 回读校验翻转是否生效；
 *           - 8'hA0/8'hE0: 切换 Observation / Idle 模式。
 */
module fault_inj_fsm (
    input wire clk,
    input wire rst,

    // SEM 原始状态输入
    input wire i_sem_init,
    input wire i_sem_obs,

    // PS <-> PL 交互接口 (接 bram_ctrl)
    input  wire        i_ps_req_toggle,
    input  wire [ 7:0] i_ps_opcode,
    input  wire [31:0] i_ps_lfa,
    output reg         o_sem_init_done,
    output reg  [ 3:0] o_sem_fsm_state,
    output reg         o_pl_ack_toggle,
    output reg  [ 2:0] o_err_code,       // 0=OK, 1=CMD超时, 2=Q回读超时, 3=注错未翻转, 4=非法指令
    output reg  [31:0] o_pre_word,
    output reg  [31:0] o_post_word,
    output reg         o_pre_bit,
    output reg         o_post_bit,

    // 对接 sem_cmd_ctrl (并行命令接口)
    output reg         o_cmd_req_toggle,
    output reg  [ 7:0] o_cmd_opcode,
    output reg  [31:0] o_cmd_lfa,
    input  wire        i_cmd_ack_toggle,
    input  wire        i_cmd_timeout,

    // 对接 sem_query_ctrl (Monitor Q 回读接口)
    output reg         o_qry_req_toggle,
    output reg  [31:0] o_qry_lfa,
    input  wire        i_qry_ack_toggle,
    input  wire [31:0] i_qry_word_data,
    input  wire        i_qry_bit_val,
    input  wire        i_qry_timeout
);

    localparam ERR_NONE        = 3'd0;
    localparam ERR_CMD_TIMEOUT = 3'd1;
    localparam ERR_QRY_TIMEOUT = 3'd2;
    localparam ERR_NO_FLIP     = 3'd3;
    localparam ERR_BAD_OPCODE  = 3'd4;

    localparam S_WAIT_INIT     = 4'd0;
    localparam S_INIT_DONE     = 4'd1;
    localparam S_WAIT_SEM_IDLE = 4'd2;
    localparam S_READY_IDLE    = 4'd3;
    localparam S_PRE_READ      = 4'd4;
    localparam S_INJECT_CMD    = 4'd5;
    localparam S_POST_READ     = 4'd6;
    localparam S_QRY_ONLY      = 4'd7;
    localparam S_MODE_CMD      = 4'd8;
    localparam S_SEM_ERR       = 4'd15;

    reg sem_init_d1;
    always @(posedge clk) begin
        if (rst) begin
            sem_init_d1 <= 1'b0;
        end else begin
            sem_init_d1 <= i_sem_init;
        end
    end

    wire init_fall_edge = (sem_init_d1 == 1'b1) && (i_sem_init == 1'b0);
    wire sem_cmd_done   = (o_cmd_req_toggle == i_cmd_ack_toggle);
    wire sem_qry_done   = (o_qry_req_toggle == i_qry_ack_toggle);
    wire ps_has_new_req = (i_ps_req_toggle != o_pl_ack_toggle);

    reg [31:0] lfa_latched;
    reg [ 7:0] opcode_latched;

    always @(posedge clk) begin
        if (rst) begin
            o_sem_init_done  <= 1'b0;
            o_sem_fsm_state  <= S_WAIT_INIT;
            o_pl_ack_toggle  <= 1'b0;
            o_err_code       <= ERR_NONE;
            o_pre_word       <= 32'd0;
            o_post_word      <= 32'd0;
            o_pre_bit        <= 1'b0;
            o_post_bit       <= 1'b0;
            o_cmd_req_toggle <= 1'b0;
            o_cmd_opcode     <= 8'd0;
            o_cmd_lfa        <= 32'd0;
            o_qry_req_toggle <= 1'b0;
            o_qry_lfa        <= 32'd0;
            lfa_latched      <= 32'd0;
            opcode_latched   <= 8'd0;
        end else begin
            case (o_sem_fsm_state)
                S_WAIT_INIT: begin
                    if (init_fall_edge || (!i_sem_init && i_sem_obs)) begin
                        o_sem_fsm_state <= S_INIT_DONE;
                    end
                end

                S_INIT_DONE: begin
                    if (i_sem_obs && sem_cmd_done) begin
                        o_cmd_opcode     <= 8'hE0;
                        o_cmd_lfa        <= 32'd0;
                        o_cmd_req_toggle <= ~o_cmd_req_toggle;
                        o_sem_fsm_state  <= S_WAIT_SEM_IDLE;
                    end
                end

                S_WAIT_SEM_IDLE: begin
                    if (sem_cmd_done) begin
                        if (i_cmd_timeout) begin
                            o_err_code      <= ERR_CMD_TIMEOUT;
                            o_sem_fsm_state <= S_SEM_ERR;
                        end else begin
                            o_sem_init_done <= 1'b1;
                            o_sem_fsm_state <= S_READY_IDLE;
                        end
                    end
                end

                S_READY_IDLE: begin
                    if (ps_has_new_req && sem_cmd_done && sem_qry_done) begin
                        lfa_latched    <= i_ps_lfa;
                        opcode_latched <= i_ps_opcode;
                        o_err_code     <= ERR_NONE;

                        case (i_ps_opcode)
                            8'h51: begin // 'Q': 仅回读目标帧字与目标位
                                o_qry_lfa        <= i_ps_lfa;
                                o_qry_req_toggle <= ~o_qry_req_toggle;
                                o_sem_fsm_state  <= S_QRY_ONLY;
                            end
                            8'hC0: begin // 注错闭环: 注前 Q 读 -> N 注错 -> 注后 Q 校验
                                o_qry_lfa        <= i_ps_lfa;
                                o_qry_req_toggle <= ~o_qry_req_toggle;
                                o_sem_fsm_state  <= S_PRE_READ;
                            end
                            8'hA0, 8'hE0: begin // 切 Observation / Idle 模式
                                o_cmd_opcode     <= i_ps_opcode;
                                o_cmd_lfa        <= 32'd0;
                                o_cmd_req_toggle <= ~o_cmd_req_toggle;
                                o_sem_fsm_state  <= S_MODE_CMD;
                            end
                            default: begin
                                o_err_code      <= ERR_BAD_OPCODE;
                                o_pl_ack_toggle <= i_ps_req_toggle;
                            end
                        endcase
                    end
                end

                S_QRY_ONLY: begin
                    if (sem_qry_done) begin
                        o_pre_word <= i_qry_word_data;
                        o_pre_bit  <= i_qry_bit_val;
                        if (i_qry_timeout) begin
                            o_err_code <= ERR_QRY_TIMEOUT;
                        end
                        o_pl_ack_toggle <= i_ps_req_toggle;
                        o_sem_fsm_state <= S_READY_IDLE;
                    end
                end

                S_PRE_READ: begin
                    if (sem_qry_done) begin
                        o_pre_word <= i_qry_word_data;
                        o_pre_bit  <= i_qry_bit_val;
                        if (i_qry_timeout) begin
                            o_err_code      <= ERR_QRY_TIMEOUT;
                            o_pl_ack_toggle <= i_ps_req_toggle;
                            o_sem_fsm_state <= S_READY_IDLE;
                        end else begin
                            o_cmd_opcode     <= opcode_latched; // 8'hC0
                            o_cmd_lfa        <= lfa_latched;
                            o_cmd_req_toggle <= ~o_cmd_req_toggle;
                            o_sem_fsm_state  <= S_INJECT_CMD;
                        end
                    end
                end

                S_INJECT_CMD: begin
                    if (sem_cmd_done) begin
                        if (i_cmd_timeout) begin
                            o_err_code      <= ERR_CMD_TIMEOUT;
                            o_pl_ack_toggle <= i_ps_req_toggle;
                            o_sem_fsm_state <= S_READY_IDLE;
                        end else begin
                            o_qry_lfa        <= lfa_latched;
                            o_qry_req_toggle <= ~o_qry_req_toggle;
                            o_sem_fsm_state  <= S_POST_READ;
                        end
                    end
                end

                S_POST_READ: begin
                    if (sem_qry_done) begin
                        o_post_word <= i_qry_word_data;
                        o_post_bit  <= i_qry_bit_val;
                        if (i_qry_timeout) begin
                            o_err_code <= ERR_QRY_TIMEOUT;
                        end else if (i_qry_bit_val == o_pre_bit) begin
                            o_err_code <= ERR_NO_FLIP; // 目标比特未发生翻转
                        end else begin
                            o_err_code <= ERR_NONE;
                        end
                        o_pl_ack_toggle <= i_ps_req_toggle;
                        o_sem_fsm_state <= S_READY_IDLE;
                    end
                end

                S_MODE_CMD: begin
                    if (sem_cmd_done) begin
                        if (i_cmd_timeout) begin
                            o_err_code <= ERR_CMD_TIMEOUT;
                        end
                        o_pl_ack_toggle <= i_ps_req_toggle;
                        o_sem_fsm_state <= S_READY_IDLE;
                    end
                end

                S_SEM_ERR: begin
                    o_sem_fsm_state <= S_SEM_ERR;
                end

                default: begin
                    o_sem_init_done  <= 1'b0;
                    o_sem_fsm_state  <= S_WAIT_INIT;
                    o_cmd_req_toggle <= 1'b0;
                    o_qry_req_toggle <= 1'b0;
                end
            endcase
        end
    end

endmodule
