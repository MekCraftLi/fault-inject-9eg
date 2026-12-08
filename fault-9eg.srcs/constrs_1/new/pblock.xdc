set_property BITSTREAM.SEU.ESSENTIALBITS YES [current_design]

set_property DONT_TOUCH true [get_cells dut_inst]
set_property DONT_TOUCH true [get_cells golden_inst]

# =============================================================================
# 参考 7045 Turbo 工程的三重物理隔离准则:
#   1. 最右上边缘角落选址 (CR X3Y4..X3Y5，远离左侧 PS/AXI 和 X3Y1..Y2 的 CONFIG_SITE_X0Y0)
#   2. 显式全资源封堵 (SLICE + DSP48E2 + RAMB18 + RAMB36，不留空心洞且不干扰 CONFIG_SITE) + SNAPPING_MODE ON
#   3. 双向隔离: pblock_static 将所有静态控制逻辑与走线限制在下半芯片 X0Y0..X2Y3，杜绝借道 X3Y4..X3Y5
# =============================================================================

# 1. 被测 33 抽头 I/Q DSP48E2 匹配滤波器 (dut_inst): 独占最右上角 CR X3Y4..X3Y5
create_pblock pblock_dut
add_cells_to_pblock [get_pblocks pblock_dut] [get_cells [list dut_inst]]
resize_pblock [get_pblocks pblock_dut] -add {SLICE_X77Y240:SLICE_X96Y359}
resize_pblock [get_pblocks pblock_dut] -add {DSP48E2_X16Y96:DSP48E2_X17Y143}
resize_pblock [get_pblocks pblock_dut] -add {RAMB18_X10Y96:RAMB18_X12Y143}
resize_pblock [get_pblocks pblock_dut] -add {RAMB36_X10Y48:RAMB36_X12Y71}
set_property IS_SOFT FALSE [get_pblocks pblock_dut]
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pblock_dut]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_dut]
set_property SNAPPING_MODE ON [get_pblocks pblock_dut]

# 2. 黄金对比 33 抽头 I/Q DSP48E2 匹配滤波器 (golden_inst): 独占 CR X2Y4..X2Y5
create_pblock pblock_golden
add_cells_to_pblock [get_pblocks pblock_golden] [get_cells [list golden_inst]]
resize_pblock [get_pblocks pblock_golden] -add {SLICE_X56Y240:SLICE_X76Y359}
resize_pblock [get_pblocks pblock_golden] -add {DSP48E2_X12Y96:DSP48E2_X15Y143}
resize_pblock [get_pblocks pblock_golden] -add {RAMB18_X7Y96:RAMB18_X9Y143}
resize_pblock [get_pblocks pblock_golden] -add {RAMB36_X7Y48:RAMB36_X9Y71}
set_property IS_SOFT FALSE [get_pblocks pblock_golden]
set_property EXCLUDE_PLACEMENT TRUE [get_pblocks pblock_golden]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_golden]
set_property SNAPPING_MODE ON [get_pblocks pblock_golden]

# 3. 静态控制逻辑限定在下半芯片 X0Y0..X2Y3，禁止静态走线借道穿过上方 X3Y4..X3Y5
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
resize_pblock [get_pblocks pblock_static] -add {CLOCKREGION_X0Y0:CLOCKREGION_X2Y3}
set_property IS_SOFT FALSE [get_pblocks pblock_static]
set_property CONTAIN_ROUTING TRUE [get_pblocks pblock_static]

# PS 通过 bram_ctrl 写入激励波形 (stim_mem) 与 RRC 长度配置 (registers[7..8]) 仅在门控时钟停止期间完成
set_false_path -from [get_cells -hier -filter {NAME =~ bram_ctrl_inst/stim_mem* || NAME =~ bram_ctrl_inst/registers_reg[7]* || NAME =~ bram_ctrl_inst/registers_reg[8]*}] -to [get_cells -hier -filter {NAME =~ rrc_channel_inst/*}]
