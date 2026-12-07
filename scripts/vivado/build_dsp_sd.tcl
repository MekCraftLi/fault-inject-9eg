# =============================================================================
# build_dsp_sd.tcl
# 1. Enable SD1 (MIO 46..51, 4Bit, CD=MIO 45) in axi_bus.bd
# 2. Run XSim verification on tb_rrc_dut
# 3. Run max-CPU (16-job) synthesis, implementation, bitstream (.bit/.ebd/.ll)
# 4. Export updated top.xsa + routed dut_inst sites & utilization reports
# =============================================================================

set proj_dir [file normalize [file join [file dirname [info script]] .. ..]]
set xpr_path [file join $proj_dir "fault-9eg.xpr"]

open_project $xpr_path

# -----------------------------------------------------------------------------
# Step 1: Configure SD1 in axi_bus.bd (MIO 46..51, 4-bit, CD = MIO 45)
# -----------------------------------------------------------------------------
set bd_file [get_files axi_bus.bd]
open_bd_design $bd_file

set ps_cell [get_bd_cells -filter {VLNV =~ "*zynq_ultra_ps_e*"}]
set cur_sd1 [get_property CONFIG.PSU__SD1__PERIPHERAL__ENABLE $ps_cell]
if {$cur_sd1 ne "1"} {
    puts "\[BUILD\] Configuring SD1 on PS cell: $ps_cell"
    set_property -dict [list \
        CONFIG.PSU__SD1__PERIPHERAL__ENABLE {1} \
        CONFIG.PSU__SD1__PERIPHERAL__IO {MIO 46 .. 51} \
        CONFIG.PSU__SD1__DATA_TRANSFER_MODE {4Bit} \
        CONFIG.PSU__SD1__SLOT_TYPE {SD 2.0} \
        CONFIG.PSU__SD1__GRP_CD__ENABLE {1} \
        CONFIG.PSU__SD1__GRP_CD__IO {MIO 45} \
    ] $ps_cell
    validate_bd_design
    save_bd_design
    generate_target all $bd_file
} else {
    puts "\[BUILD\] SD1 already enabled in axi_bus.bd"
}
set wrapper_path [make_wrapper -files $bd_file -top -force]
set wrap_obj [get_files -quiet *axi_bus_wrapper.v]
if {[llength $wrap_obj] == 0} {
    add_files -norecurse $wrapper_path
} else {
    set_property is_enabled true $wrap_obj
}
close_bd_design [current_bd_design]

# Ensure rrc_iq_dsp.v is in sources_1 and compile order is updated
if {[llength [get_files -quiet rrc_iq_dsp.v]] == 0} {
    add_files -norecurse [file join $proj_dir "fault-9eg.srcs/sources_1/dut/rrc_iq_dsp.v"]
}
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

# -----------------------------------------------------------------------------
# Step 2: Run XSim behavioral simulation for tb_rrc_dut
# -----------------------------------------------------------------------------
puts "\[BUILD\] Running XSim behavioral simulation on tb_rrc_dut..."
set_property top tb_rrc_dut [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run 50us
close_sim -force

# -----------------------------------------------------------------------------
# Step 3: Max-CPU (16 jobs) Synthesis + Implementation + Bitstream (.ebd + .ll)
# -----------------------------------------------------------------------------
set_param general.maxThreads 16

reset_run synth_1
launch_runs synth_1 -jobs 16
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    puts "\[BUILD\]\[ERR\] synth_1 failed!"
    exit 1
}

set_property STEPS.WRITE_BITSTREAM.ARGS.LOGIC_LOCATION_FILE true [get_runs impl_1]
launch_runs impl_1 -to_step write_bitstream -jobs 16
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    puts "\[BUILD\]\[ERR\] impl_1 / write_bitstream failed!"
    exit 1
}

# -----------------------------------------------------------------------------
# Step 4: Export updated XSA and routed site / utilization / timing reports
# -----------------------------------------------------------------------------
open_run impl_1

write_hw_platform -fixed -include_bit -force -file [file join $proj_dir "top.xsa"]
file copy -force [file join $proj_dir "top.xsa"] [file join $proj_dir "fault-test-ps/bsp/top.xsa"]

report_utilization -hierarchical -cells [get_cells dut_inst] -file [file join $proj_dir "rrc_dsp_util.rpt"]
report_timing_summary -delay_type min_max -max_paths 5 -file [file join $proj_dir "rrc_dsp_timing.rpt"]

# Export EVERY physical leaf cell under dut_inst/* (SLICE + DSP48E2)
set fp [open [file join $proj_dir "rrc_dut_sites.txt"] "w"]
set cells [get_cells -hier -filter {IS_PRIMITIVE == 1 && NAME =~ "dut_inst/*"}]
foreach c $cells {
    set site [get_sites -quiet -of_objects $c]
    if {$site eq ""} { continue }
    set stype [get_property SITE_TYPE $site]
    set tile  [get_tiles -quiet -of_objects $site]
    set ttype [get_property TYPE $tile]
    set ref   [get_property REF_NAME $c]
    puts $fp "cell=$c | ref=$ref | site=$site | site_type=$stype | tile=$tile | tile_type=$ttype"
}
close $fp

puts "\[BUILD\] ALL VIVADO STEPS COMPLETED SUCCESSFULLY!"
close_project
exit 0
