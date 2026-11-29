`timescale 1 ps / 1 ps

/**
  * @brief BRAM寄存器映射逻辑
  * @param
  * 	addr 寻址
  *		data_in 写入的数据
  *		data_out 读出的数据
  * 	we 读写标志
  *
  *		sem_command_code SEM的命令码，操作+LFA
  *		sem_status_* SEM的四种状态
  *		sem_init_done SEM完成初始化且进入IDLE标志位
  */

module bram_ctrl (
    input  wire        rst,
    input  wire        clk,
    input  wire        en,
    /* 数据读写 */
    input  wire [12:0] addr,
    input  wire [31:0] data_in,
    output wire [31:0] data_out,
    input  wire [ 3:0] we,

    /* SEM控制与反馈 */
    output wire [43:0] sem_command_code,
    input  wire        sem_status_initialization,
    input  wire        sem_status_observation,
    input  wire        sem_status_injection,
    input  wire        sem_status_classification,
    input  wire        sem_init_done,

    /* 状态机反馈 */
    input  wire [ 3:0] fsm_status,
    input  wire        fsm_ack,
    output wire        ps_req_toggle,
    output wire        soft_reset
);

    reg [31:0] data_out_reg;
    reg [31:0] registers [0:31];

    integer i;

    localparam SEM_COMMAND_ADDR = 0;
    localparam SEM_COMMAND_TYPE = 1;
    localparam PS_REG_TOGGLE    = 2;
    localparam PS_SOFT_RESET    = 3;

    assign sem_command_code = {registers[SEM_COMMAND_TYPE][11:0], registers[SEM_COMMAND_ADDR][31:0]};
    assign ps_req_toggle    = registers[PS_REG_TOGGLE][0];
    assign soft_reset       = registers[PS_SOFT_RESET][0];
    assign data_out         = data_out_reg;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'H0000_0000;
            end
            data_out_reg <= 32'H0000_0000;
        end else if (en == 1'b1 && we == 4'HF) begin
            /* 寄存器写入逻辑 */
            case (addr)
                13'H0000: registers[SEM_COMMAND_ADDR] <= data_in;
                13'H0004: registers[SEM_COMMAND_TYPE] <= data_in;
                13'H0008: ;  // SEM状态只读
                13'H000C: registers[PS_REG_TOGGLE] <= data_in;
                13'H0010: ;  // PL状态只读
                13'H0014: ;  // PL侧应答只读
                13'H0018: registers[PS_SOFT_RESET] <= data_in;
                default:  ;
            endcase
        end else if (en == 1'b1 && we == 4'H0) begin
            /* 寄存器读出逻辑 */
            case (addr)
                13'H0000: data_out_reg <= registers[SEM_COMMAND_ADDR];
                13'H0004: data_out_reg <= registers[SEM_COMMAND_TYPE];
                13'H0008:
                data_out_reg <= {
                    27'b0,
                    sem_status_initialization,
                    sem_status_observation,
                    sem_status_injection,
                    sem_status_classification,
                    sem_init_done
                };
                13'H000C: data_out_reg <= registers[PS_REG_TOGGLE];
                13'H0010: data_out_reg <= {28'b0, fsm_status};
                13'H0014: data_out_reg <= {31'b0, fsm_ack};
                13'H0018: data_out_reg <= registers[PS_SOFT_RESET];
                default:  data_out_reg <= 32'H0000_0000;
            endcase
        end
    end

endmodule
