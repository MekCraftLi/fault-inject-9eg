`timescale 1 ps / 1 ps

module sem_cmd_ctrl (
    input wire clk,
    input wire rst,

    input wire        i_req_toggle,
    input wire [ 7:0] i_cmd_opcode,
    input wire [31:0] i_lfa,
    input wire        command_busy,

    output reg o_ack_toggle,
    output reg o_timeout,
    output reg o_inject_strobe,
    output reg o_command_code
	
	// SEM IP 控制
	input wire i_sem_busy,
	input wire i_sem_obs,
	input wire i_sem_inj,
	input wire o_sem_strobe,
	input wire [43:0] o_sem_code
);


    localparam C_IDLE = 4'b0000;
    localparam C_WAIT_BUSY_RISE = 4'b0001;
    localparam C_WAIT_BUSY_FALL = 4'b0010;
    localparam C_DONE = 4'b0011;

    reg [3:0] state;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= C_IDLE;
        end else begin
            case (state)


                C_IDLE: begin
					// 空闲模式下，发现有翻转信号，启动执行指令
                    if (i_req_toggle ~= o_ack_toggle) begin
                        o_command_code  <= {i_command_type, 4'b0000, i_lfa};
						// 先拉高,然后转移到等待拉高
                        o_inject_strobe <= 1'b1;
						state <= C_WAIT_BUSY_RISE
                    end

                end

            endcase
        end
    end
endmodule
