set_property BITSTREAM.SEU.ESSENTIALBITS YES [current_design]

set_property DONT_TOUCH true [get_cells dut_inst]
set_property DONT_TOUCH true [get_cells golden_inst]

# =============================================================================
# 参考 7045 Turbo 工程的三重物理隔离准则:
#   1. 边缘角落独立 Clock Region 选址 (最右侧 X3 列，远离左侧 PS/AXI/SEM)
#   2. 整 CR 全资源封堵 (自动涵盖 SLICE + DSP48E2 + RAMB18 + RAMB36，不留空心洞) + SNAPPING_MODE ON
#   3. 双向隔离: pblock_static 限制静态逻辑在 X0..X2，pblock_dut/golden 独立独占 X3 列
# =============================================================================

# 1. 被测 33 抽头 I/Q DSP48E2 匹配滤波器 (dut_inst): 独占最右上边缘 CR X3Y2..X3Y3 (96 DSP48E2 + 2400 SLICE)
create_pblock pblock_dut
add_cells_to_pblock [get_pblocks pblock_dut] [get_cells [list dut_inst]]
resize_pblock [get_pblocks pblock_dut] -add {CLOCKREGION_X3Y2:CLOCKREGION_X3Y3}
set_property IS_SOFT FALSE [get_pblocks pblock_dut]
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pblock_dut]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_dut]
set_property SNAPPING_MODE ON [get_pblocks pblock_dut]

# 2. 黄金对比 33 抽头 I/Q DSP48E2 匹配滤波器 (golden_inst): 独占最右下边缘 CR X3Y0..X3Y1
create_pblock pblock_golden
add_cells_to_pblock [get_pblocks pblock_golden] [get_cells [list golden_inst]]
resize_pblock [get_pblocks pblock_golden] -add {CLOCKREGION_X3Y0:CLOCKREGION_X3Y1}
set_property IS_SOFT FALSE [get_pblocks pblock_golden]
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pblock_golden]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_golden]
set_property SNAPPING_MODE ON [get_pblocks pblock_golden]

# 3. 静态控制逻辑限定在左/中侧 X0..X2，禁止静态走线借道穿过 X3 列 (防 AXI/SEM 卡死)
create_pblock pblock_static
add_cells_to_pblock [get_pblocks pblock_static] [get_cells -quiet [list \
    bram_ctrl_inst \
    fault_inj_fsm_inst \
    sem_cmd_ctrl_inst \
    sem_query_ctrl_inst \
    dut_runner_inst \
    rrc_channel_inst \
    fim_dut_inst \
    fim_golden_inst \
]]
resize_pblock [get_pblocks pblock_static] -add {CLOCKREGION_X0Y0:CLOCKREGION_X2Y6}
set_property IS_SOFT FALSE [get_pblocks pblock_static]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_static]

# PS 通过 bram_ctrl 写入激励波形 (stim_mem) 与 RRC 长度配置 (registers[7..8]) 仅在门控时钟停止期间完成
set_false_path -from [get_cells -hier -filter {NAME =~ bram_ctrl_inst/stim_mem* || NAME =~ bram_ctrl_inst/registers_reg[7]* || NAME =~ bram_ctrl_inst/registers_reg[8]*}] -to [get_cells -hier -filter {NAME =~ rrc_channel_inst/*}]
