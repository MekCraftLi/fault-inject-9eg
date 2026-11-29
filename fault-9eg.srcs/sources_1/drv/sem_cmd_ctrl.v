`timescale 1 ps / 1 ps

module sem_cmd_ctrl #(
    parameter integer TIMEOUT_CYCLES = 32'd10_000_000  // 默认 100ms @ 100MHz
) (
    input wire clk,
    input wire rst,

    // 与 fault_inj_fsm 的两相翻转握手接口
    input  wire        i_req_toggle,
    input  wire [ 7:0] i_cmd_opcode,
    input  wire [31:0] i_lfa,
    output reg         o_ack_toggle,
    output reg         o_timeout,

    // 对接 SEM IP (sem_ultra_0_support)
    input  wire        i_sem_busy,
    input  wire        i_sem_obs,
    input  wire        i_sem_inj,
    output reg         o_sem_strobe,
    output reg  [43:0] o_sem_code
);

    localparam C_IDLE           = 4'b0000;
    localparam C_WAIT_BUSY_RISE = 4'b0001;
    localparam C_WAIT_BUSY_FALL = 4'b0010;
    localparam C_DONE           = 4'b0011;

    reg [ 3:0] state;
    reg [ 7:0] opcode_latched;
    reg [31:0] timeout_cnt;

    wire has_new_req = (i_req_toggle != o_ack_toggle);

    // 根据命令类型判断前提条件是否满足
    wire precond_ok = (!i_sem_busy) && (
        (i_cmd_opcode == 8'hE0) ? i_sem_obs :
        (i_cmd_opcode == 8'hC0) ? (!i_sem_obs && !i_sem_inj) :
        (i_cmd_opcode == 8'hA0) ? (!i_sem_obs && !i_sem_inj) :
        1'b1
    );

    // 根据命令类型判断状态切换是否完全到位
    wire status_settled =
        (opcode_latched == 8'hE0) ? (!i_sem_obs) :
        (opcode_latched == 8'hC0) ? (!i_sem_inj) :
        (opcode_latched == 8'hA0) ? i_sem_obs :
        1'b1;

    always @(posedge clk) begin
        if (rst) begin
            state          <= C_IDLE;
            o_ack_toggle   <= 1'b0;
            o_timeout      <= 1'b0;
            o_sem_strobe   <= 1'b0;
            o_sem_code     <= 44'd0;
            opcode_latched <= 8'd0;
            timeout_cnt    <= 32'd0;
        end else begin
            // 默认拉低单周期脉冲
            o_sem_strobe <= 1'b0;

            case (state)
                C_IDLE: begin
                    timeout_cnt <= 32'd0;
                    if (has_new_req) begin
                        if (precond_ok) begin
                            o_timeout      <= 1'b0;
                            o_sem_code     <= {i_cmd_opcode, 4'b0000, i_lfa};
                            opcode_latched <= i_cmd_opcode;
                            o_sem_strobe   <= 1'b1;
                            state          <= C_WAIT_BUSY_RISE;
                        end else if (timeout_cnt >= TIMEOUT_CYCLES) begin
                            o_timeout    <= 1'b1;
                            o_ack_toggle <= i_req_toggle;
                        end else begin
                            timeout_cnt <= timeout_cnt + 32'd1;
                        end
                    end
                end

                C_WAIT_BUSY_RISE: begin
                    if (i_sem_busy) begin
                        timeout_cnt <= 32'd0;
                        state       <= C_WAIT_BUSY_FALL;
                    end else if (timeout_cnt >= TIMEOUT_CYCLES) begin
                        o_timeout    <= 1'b1;
                        o_ack_toggle <= i_req_toggle;
                        state        <= C_IDLE;
                    end else begin
                        timeout_cnt <= timeout_cnt + 32'd1;
                    end
                end

                C_WAIT_BUSY_FALL: begin
                    if (!i_sem_busy && status_settled) begin
                        timeout_cnt <= 32'd0;
                        state       <= C_DONE;
                    end else if (timeout_cnt >= TIMEOUT_CYCLES) begin
                        o_timeout    <= 1'b1;
                        o_ack_toggle <= i_req_toggle;
                        state        <= C_IDLE;
                    end else begin
                        timeout_cnt <= timeout_cnt + 32'd1;
                    end
                end

                C_DONE: begin
                    o_ack_toggle <= i_req_toggle;
                    state        <= C_IDLE;
                end

                default: begin
                    state        <= C_IDLE;
                    o_sem_strobe <= 1'b0;
                end
            endcase
        end
    end

endmodule
