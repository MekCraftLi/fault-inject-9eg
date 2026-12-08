set_property BITSTREAM.SEU.ESSENTIALBITS YES [current_design]

set_property DONT_TOUCH true [get_cells dut_inst]
set_property DONT_TOUCH true [get_cells golden_inst]

# 将被测 33 抽头 I/Q DSP48E2 匹配滤波器 (dut_inst) 硬锁定在 CR X1Y1..X1Y3 的物理连续矩形内:
#   - SLICE_X43Y60:SLICE_X51Y239 + DSP48E2_X8Y24:DSP48E2_X9Y95
#   - 开启 EXCLUDE_PLACEMENT + CONTAIN_ROUTING，确保该矩形内全部 SLICE + INT 互联 + DSP 配置帧
#     100% 专属于 dut_inst，零外部静态逻辑/走线侵入，可安全对整个 PBlock 全量 CRAM 配置帧注错
create_pblock pblock_dut
add_cells_to_pblock [get_pblocks pblock_dut] [get_cells [list dut_inst]]
resize_pblock [get_pblocks pblock_dut] -add {SLICE_X43Y60:SLICE_X51Y239}
resize_pblock [get_pblocks pblock_dut] -add {DSP48E2_X8Y24:DSP48E2_X9Y95}
set_property IS_SOFT FALSE [get_pblocks pblock_dut]
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pblock_dut]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_dut]

# 将黄金对比 33 抽头 I/Q DSP48E2 匹配滤波器 (golden_inst) 硬隔离到 CR X2Y1..X2Y3 的独立连续矩形
create_pblock pblock_golden
add_cells_to_pblock [get_pblocks pblock_golden] [get_cells [list golden_inst]]
resize_pblock [get_pblocks pblock_golden] -add {SLICE_X67Y60:SLICE_X75Y239}
resize_pblock [get_pblocks pblock_golden] -add {DSP48E2_X13Y24:DSP48E2_X14Y95}
set_property IS_SOFT FALSE [get_pblocks pblock_golden]
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pblock_golden]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_golden]

# PS 通过 bram_ctrl 写入激励波形 (stim_mem) 与 RRC 长度配置 (registers[7..8]) 仅在门控时钟 dut_clk/golden_clk
# 停止期间完成，整个 R_RESET/R_RUN 期间均保持静态不变，因此跳过 pl_clk -> BUFGCE(dut_clk) 伪保持检查
set_false_path -from [get_cells -hier -filter {NAME =~ bram_ctrl_inst/stim_mem* || NAME =~ bram_ctrl_inst/registers_reg[7]* || NAME =~ bram_ctrl_inst/registers_reg[8]*}] -to [get_cells -hier -filter {NAME =~ rrc_channel_inst/*}]
