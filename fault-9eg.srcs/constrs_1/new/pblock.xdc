set_property BITSTREAM.SEU.ESSENTIALBITS YES [current_design]

set_property DONT_TOUCH true [get_cells dut_inst]
set_property DONT_TOUCH true [get_cells golden_inst]

# 将被测 25 阶 RRC 匹配滤波器 (dut_inst) 硬锁定在 CR X1Y1..X1Y3 的纯 CLEL_R 双列 (360 Slices = 2880 LUTs / 5760 FFs，0 CLEM/0 DSP)
create_pblock pblock_dut
add_cells_to_pblock [get_pblocks pblock_dut] [get_cells [list dut_inst]]
resize_pblock [get_pblocks pblock_dut] -add {SLICE_X47Y60:SLICE_X48Y239}
set_property IS_SOFT FALSE [get_pblocks pblock_dut]
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pblock_dut]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_dut]

# 将黄金对比 RRC 匹配滤波器 (golden_inst) 硬隔离到独立 Clock Region CR X2Y1..X2Y3 的纯 CLEL_R 双列
create_pblock pblock_golden
add_cells_to_pblock [get_pblocks pblock_golden] [get_cells [list golden_inst]]
resize_pblock [get_pblocks pblock_golden] -add {SLICE_X59Y60:SLICE_X60Y239}
set_property IS_SOFT FALSE [get_pblocks pblock_golden]
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pblock_golden]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_golden]

# PS 通过 bram_ctrl 写入激励波形 (stim_mem) 与 RRC 长度配置 (registers[7..8]) 仅在门控时钟 dut_clk/golden_clk
# 停止期间完成，整个 R_RESET/R_RUN 期间均保持静态不变，因此跳过 pl_clk -> BUFGCE(dut_clk) 伪保持检查
set_false_path -from [get_cells -hier -filter {NAME =~ bram_ctrl_inst/stim_mem* || NAME =~ bram_ctrl_inst/registers_reg[7]* || NAME =~ bram_ctrl_inst/registers_reg[8]*}] -to [get_cells -hier -filter {NAME =~ rrc_channel_inst/*}]

