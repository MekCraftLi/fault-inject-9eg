set_property BITSTREAM.SEU.ESSENTIALBITS YES [current_design]

set_property DONT_TOUCH true [get_cells dut_inst]
set_property DONT_TOUCH true [get_cells golden_inst]

# 将被测 adder_dut (dut_inst) 锁定在有效 PL 区域 CR X1Y2 (原 X22Y0:X23Y59 处于 ZU9EG PS 硅区无可用站点)
create_pblock pblock_dut
add_cells_to_pblock [get_pblocks pblock_dut] [get_cells [list dut_inst]]
resize_pblock [get_pblocks pblock_dut] -add {SLICE_X42Y120:SLICE_X43Y179}

# 将黄金对比 adder_dut (golden_inst) 物理隔离到独立 Clock Region CR X2Y2，避免与目标帧共帧被误伤
create_pblock pblock_golden
add_cells_to_pblock [get_pblocks pblock_golden] [get_cells [list golden_inst]]
resize_pblock [get_pblocks pblock_golden] -add {SLICE_X60Y120:SLICE_X61Y179}
