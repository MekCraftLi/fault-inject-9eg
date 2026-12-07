`timescale 1 ps / 1 ps

/**
 * @brief BRAM寄存器映射与 RRC 波形/参数存储逻辑 (8KB AXI BRAM 地址空间: 0x0000..0x1FFF)
 *        0x0000 (RW): SEM_COMMAND_ADDR (32-bit LFA)
 *        0x0004 (RW): SEM_COMMAND_TYPE ([7:0] opcode: 0x51='Q', 0xC0=Inject+Run, 0xC1=Recover, 0xD0=RunOnly, 0xA0=Obs, 0xE0=Idle)
 *        0x0008 (RO): SEM状态与就绪通知 {27'b0, init, obs, inj, cls, sem_init_done}
 *        0x000C (RW): PS_REG_TOGGLE    ([0] 两相请求翻转位)
 *        0x0010 (RO): fsm_status       ({28'b0, fsm_status[3:0]})
 *        0x0014 (RO): fsm_ack_status   ({21'b0, dut_mismatch, fail_count[3:0], post_bit, pre_bit, err_code[2:0], fsm_ack})
 *        0x0018 (RW): PS_SOFT_RESET    ([0] 软复位)
 *        0x001C (RO): qry_pre_word     (注前/单独 Q 回读 32-bit 配置字)
 *        0x0020 (RO): qry_post_word    (注后 Q 回读 32-bit 配置字)
 *        0x0024 (RW): DUT_PARAM1       (保留/通用参数 1)
 *        0x0028 (RW): DUT_PARAM2       (保留/通用参数 2)
 *        0x002C (RW): DUT_EXEC_CYCLES  (运行周期数，0 表示默认)
 *        0x0030 (RO): dut_result       (代表输出 / 首个失配 DUT 样本)
 *        0x0034 (RO): golden_result    (代表输出 / 首个失配 Golden 样本)
 *        0x0038 (RO): fail_count       ({28'b0, fail_count[3:0]} 翻转失败次数)
 *        0x0040 (RO): rrc_mismatch_cnt ({16'b0, mismatch_cnt[15:0]})
 *        0x0044 (RO): rrc_first_err    ({dut_valid_cnt[7:0], gld_valid_cnt[7:0], first_err_idx[15:0]})
 *        0x0048 (RO): rrc_max_abs_err  (最大绝对偏差)
 *        0x004C (RO): rrc_sym_err_cnt  ({16'b0, sym_err_cnt[15:0]} 符号判决误码次数)
 *        0x0100 (RW): rrc_len_cfg      ({16'b0, flush_len[7:0], sample_len[7:0]})
 *        0x0104 (RW): rrc_sym_cfg      ({8'b0, num_syms[7:0], sym_step[7:0], sym_offset[7:0]})
 *        0x0200..0x03FC (RW): stim_mem[0:127]       ({I_Q14[15:0], Q_Q14[15:0]} 复数激励波形)
 *        0x0400..0x05FC (RO): dut_out_i_mem[0:127]  (sfix32_En28 DUT I路滤波输出序列)
 *        0x0600..0x07FC (RO): gld_out_i_mem[0:127]  (sfix32_En28 Golden I路滤波输出序列)
 *        0x0800..0x09FC (RO): dut_out_q_mem[0:127]  (sfix32_En28 DUT Q路滤波输出序列)
 *        0x0A00..0x0BFC (RO): gld_out_q_mem[0:127]  (sfix32_En28 Golden Q路滤波输出序列)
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

    /* RRC 参数输出与激励读端口 */
    output wire [ 7:0] rrc_sample_len,
    output wire [ 7:0] rrc_flush_len,
    output wire [ 7:0] rrc_sym_offset,
    output wire [ 7:0] rrc_sym_step,
    output wire [ 7:0] rrc_num_syms,
    input  wire [ 6:0] rrc_dut_stim_idx,
    output wire [31:0] rrc_dut_stim_iq,
    input  wire [ 6:0] rrc_gld_stim_idx,
    output wire [31:0] rrc_gld_stim_iq,

    /* RRC 比对摘要与输出波形读端口 */
    input  wire [15:0] rrc_mismatch_cnt,
    input  wire [15:0] rrc_first_err_idx,
    input  wire [ 7:0] rrc_dut_valid_cnt,
    input  wire [ 7:0] rrc_gld_valid_cnt,
    input  wire [31:0] rrc_max_abs_err,
    input  wire [15:0] rrc_sym_err_cnt,
    output wire [ 6:0] rrc_ps_out_rd_addr,
    input  wire [31:0] rrc_ps_dut_out_i_rdata,
    input  wire [31:0] rrc_ps_gld_out_i_rdata,
    input  wire [31:0] rrc_ps_dut_out_q_rdata,
    input  wire [31:0] rrc_ps_gld_out_q_rdata,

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
    reg [ 2:0] rd_sel_d1;
    reg [31:0] registers [0:31];

    // 激励样本区 (0x0200..0x03FC, 128 x 32-bit = {I[15:0], Q[15:0]})
    (* ram_style = "distributed" *) reg [31:0] stim_mem [0:127];

    integer i;
    initial begin
        for (i = 0; i < 128; i = i + 1) begin
            stim_mem[i] = 32'd0;
        end
    end

    localparam SEM_COMMAND_ADDR = 0;
    localparam SEM_COMMAND_TYPE = 1;
    localparam PS_REG_TOGGLE    = 2;
    localparam PS_SOFT_RESET    = 3;
    localparam DUT_PARAM1       = 4;
    localparam DUT_PARAM2       = 5;
    localparam DUT_EXEC_CYCLES  = 6;
    localparam RRC_LEN_CFG      = 7;
    localparam RRC_SYM_CFG      = 8;

    assign sem_command_addr = registers[SEM_COMMAND_ADDR];
    assign sem_command_type = registers[SEM_COMMAND_TYPE][7:0];
    assign sem_command_code = {registers[SEM_COMMAND_TYPE][11:0], registers[SEM_COMMAND_ADDR][31:0]};
    assign ps_req_toggle    = registers[PS_REG_TOGGLE][0];
    assign soft_reset       = registers[PS_SOFT_RESET][0];
    assign dut_param1       = registers[DUT_PARAM1];
    assign dut_param2       = registers[DUT_PARAM2];
    assign dut_exec_cycles  = registers[DUT_EXEC_CYCLES];

    assign rrc_sample_len   = registers[RRC_LEN_CFG][7:0];
    assign rrc_flush_len    = registers[RRC_LEN_CFG][15:8];
    assign rrc_sym_offset   = registers[RRC_SYM_CFG][7:0];
    assign rrc_sym_step     = registers[RRC_SYM_CFG][15:8];
    assign rrc_num_syms     = registers[RRC_SYM_CFG][23:16];

    assign rrc_dut_stim_iq    = stim_mem[rrc_dut_stim_idx];
    assign rrc_gld_stim_iq    = stim_mem[rrc_gld_stim_idx];
    assign rrc_ps_out_rd_addr = addr[8:2];

    assign data_out = (rd_sel_d1 == 3'd1) ? rrc_ps_dut_out_i_rdata :
                      (rd_sel_d1 == 3'd2) ? rrc_ps_gld_out_i_rdata :
                      (rd_sel_d1 == 3'd3) ? rrc_ps_dut_out_q_rdata :
                      (rd_sel_d1 == 3'd4) ? rrc_ps_gld_out_q_rdata : data_out_reg;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'H0000_0000;
            end
            registers[RRC_LEN_CFG]     <= 32'H0000_1C64; // flush=28, sample=100
            registers[RRC_SYM_CFG]     <= 32'H0022_0220; // num_syms=34, step=2, offset=32
            registers[DUT_EXEC_CYCLES] <= 32'd136;
            data_out_reg               <= 32'H0000_0000;
            rd_sel_d1                  <= 3'd0;
        end else begin
            rd_sel_d1 <= 3'd0;
            if (en == 1'b1 && we == 4'HF) begin
                if (addr[12:9] == 4'h1) begin
                    stim_mem[addr[8:2]] <= data_in;
                end else begin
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
                        13'H0100: registers[RRC_LEN_CFG]      <= data_in;
                        13'H0104: registers[RRC_SYM_CFG]      <= data_in;
                        default:  ;
                    endcase
                end
            end else if (en == 1'b1 && we == 4'H0) begin
                if (addr[12:9] == 4'h1) begin
                    data_out_reg <= stim_mem[addr[8:2]];
                end else if (addr[12:9] == 4'h2) begin
                    rd_sel_d1 <= 3'd1;
                end else if (addr[12:9] == 4'h3) begin
                    rd_sel_d1 <= 3'd2;
                end else if (addr[12:9] == 4'h4) begin
                    rd_sel_d1 <= 3'd3;
                end else if (addr[12:9] == 4'h5) begin
                    rd_sel_d1 <= 3'd4;
                end else begin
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
                        13'H0040: data_out_reg <= {16'b0, rrc_mismatch_cnt};
                        13'H0044: data_out_reg <= {rrc_dut_valid_cnt, rrc_gld_valid_cnt, rrc_first_err_idx};
                        13'H0048: data_out_reg <= rrc_max_abs_err;
                        13'H004C: data_out_reg <= {16'b0, rrc_sym_err_cnt};
                        13'H0100: data_out_reg <= registers[RRC_LEN_CFG];
                        13'H0104: data_out_reg <= registers[RRC_SYM_CFG];
                        default:  data_out_reg <= 32'H0000_0000;
                    endcase
                end
            end

            // 软复位期间同步清零 PS_REG_TOGGLE，避免释放后因与 PL ack 不一致而误重触发
            if (soft_reset) begin
                registers[PS_REG_TOGGLE] <= 32'H0000_0000;
            end
        end
    end

endmodule
