`timescale 1 ps / 1 ps

module fault_inj_fsm (
    input wire clk,
    input wire rst,

    input wire i_sem_init,
    input wire i_sem_obs,


    output reg       o_sem_init_done,
    output reg [3:0] o_sem_fsm_state,

    output reg         o_cmd_req_toggle,  // 启动命令
    output reg  [ 7:0] o_cmd_opcode,      //操作码
    output reg  [31:0] o_cmd_lfa,         // LFA
    input  wire        i_cmd_ack_toggle,  // 命令执行完成
    input  wire        i_cmd_timeout      // 命令超时
);

    reg sem_init_d1;


    always @(posedge clk) begin
        if (rst) begin
            sem_init_d1 <= 1'b0;
        end else begin
            sem_init_d1 <= i_sem_init;
        end
    end



    // 检测 sem_init 信号的下降沿
    wire init_fall_edge = (sem_init_d1 == 1'b1) && (i_sem_init == 1'b0);
    wire sem_cmd_done = (o_cmd_req_toggle == i_cmd_ack_toggle);


    localparam S_WAIT_INIT = 4'b0000;
    localparam S_INIT_DONE = 4'b0001;
    localparam S_WAIT_SEM_DONE = 4'b0010;
    localparam S_STATUS_IDLE = 4'b0011;
    localparam S_SEM_ERR = 4'b1111;

    always @(posedge clk) begin
        if (rst) begin
            o_sem_init_done  <= 1'b0;
            o_sem_fsm_state  <= S_WAIT_INIT;
            o_cmd_req_toggle <= 1'b0;
            o_cmd_opcode     <= 8'd0;
            o_cmd_lfa        <= 32'd0;
        end else begin
            case (o_sem_fsm_state)



                S_WAIT_INIT: begin
                    // 等待 sem_init 信号的下降沿，或者OBS状态下的初始化完成
                    if (init_fall_edge || (!i_sem_init && i_sem_obs)) begin
                        o_sem_fsm_state <= S_INIT_DONE;
                    end
                end

                S_INIT_DONE: begin
                    // 判断SEM完成了初始化之后，如果在OBS状态，应该让SEM进入IDLE状态
                    if (i_sem_obs) begin
                        if (sem_cmd_done) begin
                            o_cmd_opcode     <= 8'hE0;
                            o_cmd_lfa        <= 32'b0;
                            o_cmd_req_toggle <= ~o_cmd_req_toggle;
                            o_sem_fsm_state  <= S_WAIT_SEM_DONE;
                        end
                    end
                end

                S_WAIT_SEM_DONE: begin
                    if (i_cmd_timeout) begin
                        o_sem_fsm_state <= S_SEM_ERR;
                    end else if (sem_cmd_done) begin
                        // 只有在确认 SEM 已经切换到 IDLE 状态后，才向 PS 拉高完成通知
                        o_sem_init_done <= 1'b1;
                        o_sem_fsm_state <= S_STATUS_IDLE;
                    end
                end

                S_STATUS_IDLE: begin
                    o_sem_fsm_state <= S_STATUS_IDLE;
                end

                S_SEM_ERR: begin
                    o_sem_fsm_state <= S_SEM_ERR;
                end

                default: begin
                    o_sem_init_done  <= 1'b0;
                    o_sem_fsm_state  <= S_WAIT_INIT;
                    o_cmd_req_toggle <= 1'b0;
                end
            endcase
        end
    end




endmodule
