`timescale 1 ps / 1 ps

/**
 * @brief BRAM寄存器映射逻辑
 *        0x0000 (RW): SEM_COMMAND_ADDR (32-bit LFA)
 *        0x0004 (RW): SEM_COMMAND_TYPE ([7:0] opcode: 0x51='Q', 0xC0=Inject+RunDUT, 0xC1=Recover, 0xA0=Obs, 0xE0=Idle)
 *        0x0008 (RO): SEM状态与就绪通知 {27'b0, init, obs, inj, cls, sem_init_done}
 *        0x000C (RW): PS_REG_TOGGLE    ([0] 两相请求翻转位)
 *        0x0010 (RO): fsm_status       ({28'b0, fsm_status[3:0]})
 *        0x0014 (RO): fsm_ack_status   ({21'b0, dut_mismatch, fail_count[3:0], post_bit, pre_bit, err_code[2:0], fsm_ack})
 *        0x0018 (RW): PS_SOFT_RESET    ([0] 软复位)
 *        0x001C (RO): qry_pre_word     (注前/单独 Q 回读 32-bit 配置字)
 *        0x0020 (RO): qry_post_word    (注后 Q 回读 32-bit 配置字)
 *        0x0024 (RW): DUT_PARAM1       (待测与黄金加法器输入 1)
 *        0x0028 (RW): DUT_PARAM2       (待测与黄金加法器输入 2)
 *        0x002C (RW): DUT_EXEC_CYCLES  (运行周期数，0 表示默认 10 周期)
 *        0x0030 (RO): dut_result       (受测加法器结果)
 *        0x0034 (RO): golden_result    (黄金加法器结果)
 *        0x0038 (RO): fail_count       ({28'b0, fail_count[3:0]} 翻转失败次数)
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
    output wire [31:0] sem_command_addr,
    output wire [ 7:0] sem_command_type,
    output wire [43:0] sem_command_code,
    input  wire        sem_status_initialization,
    input  wire        sem_status_observation,
    input  wire        sem_status_injection,
    input  wire        sem_status_classification,
    input  wire        sem_init_done,

    /* DUT/Golden 配置输出 */
    output wire [31:0] dut_param1,
    output wire [31:0] dut_param2,
    output wire [31:0] dut_exec_cycles,

    /* 状态机反馈、回读与计算结果 */
    input  wire [ 3:0] fsm_status,
    input  wire        fsm_ack,
    input  wire [ 2:0] fsm_err_code,
    input  wire        qry_pre_bit,
    input  wire        qry_post_bit,
    input  wire [ 3:0] qry_fail_count,
    input  wire [31:0] qry_pre_word,
    input  wire [31:0] qry_post_word,
    input  wire [31:0] dut_result,
    input  wire [31:0] golden_result,
    input  wire        dut_mismatch,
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
    localparam DUT_PARAM1       = 4;
    localparam DUT_PARAM2       = 5;
    localparam DUT_EXEC_CYCLES  = 6;

    assign sem_command_addr = registers[SEM_COMMAND_ADDR];
    assign sem_command_type = registers[SEM_COMMAND_TYPE][7:0];
    assign sem_command_code = {registers[SEM_COMMAND_TYPE][11:0], registers[SEM_COMMAND_ADDR][31:0]};
    assign ps_req_toggle    = registers[PS_REG_TOGGLE][0];
    assign soft_reset       = registers[PS_SOFT_RESET][0];
    assign dut_param1       = registers[DUT_PARAM1];
    assign dut_param2       = registers[DUT_PARAM2];
    assign dut_exec_cycles  = registers[DUT_EXEC_CYCLES];
    assign data_out         = data_out_reg;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'H0000_0000;
            end
            data_out_reg <= 32'H0000_0000;
        end else begin
            if (en == 1'b1 && we == 4'HF) begin
                /* 寄存器写入逻辑 */
                case (addr)
                    13'H0000: registers[SEM_COMMAND_ADDR] <= data_in;
                    13'H0004: registers[SEM_COMMAND_TYPE] <= data_in;
                    13'H0008: ;  // SEM状态只读
                    13'H000C: registers[PS_REG_TOGGLE]    <= data_in;
                    13'H0010: ;  // PL状态只读
                    13'H0014: ;  // PL侧应答只读
                    13'H0018: registers[PS_SOFT_RESET]    <= data_in;
                    13'H0024: registers[DUT_PARAM1]       <= data_in;
                    13'H0028: registers[DUT_PARAM2]       <= data_in;
                    13'H002C: registers[DUT_EXEC_CYCLES]  <= data_in;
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
                    13'H0014:
                    data_out_reg <= {
                        21'b0,
                        dut_mismatch,
                        qry_fail_count,
                        qry_post_bit,
                        qry_pre_bit,
                        fsm_err_code,
                        fsm_ack
                    };
                    13'H0018: data_out_reg <= registers[PS_SOFT_RESET];
                    13'H001C: data_out_reg <= qry_pre_word;
                    13'H0020: data_out_reg <= qry_post_word;
                    13'H0024: data_out_reg <= registers[DUT_PARAM1];
                    13'H0028: data_out_reg <= registers[DUT_PARAM2];
                    13'H002C: data_out_reg <= registers[DUT_EXEC_CYCLES];
                    13'H0030: data_out_reg <= dut_result;
                    13'H0034: data_out_reg <= golden_result;
                    13'H0038: data_out_reg <= {28'b0, qry_fail_count};
                    default:  data_out_reg <= 32'H0000_0000;
                endcase
            end

            // 软复位期间同步清零 PS_REG_TOGGLE，避免释放后因与 PL ack 不一致而误重触发
            if (soft_reset) begin
                registers[PS_REG_TOGGLE] <= 32'H0000_0000;
            end
        end
    end

endmodule
