open_checkpoint "C:/Project/ZYNQ_test/fault-9eg/fault-9eg.runs/impl_1/top_routed.dcp"

set dut_cells [get_cells -hier -filter {NAME =~ *dut_inst/*}]
puts "DUT Primitive Cells: [llength $dut_cells]"

set occupied_sites [get_sites -of_objects $dut_cells]
puts "Occupied sites: [llength $occupied_sites]"
foreach s $occupied_sites {
    set t [get_tiles -of_objects $s]
    puts "  Site: $s | Tile: $t"
}

set occupied_tiles [lsort -unique [get_tiles -of_objects $occupied_sites]]
puts "Occupied Tiles: $occupied_tiles"

# Write logic location file
write_bitstream -logic_location_file -force "C:/Project/ZYNQ_test/fault-9eg/fault-9eg.runs/impl_1/top.bit"

exit
