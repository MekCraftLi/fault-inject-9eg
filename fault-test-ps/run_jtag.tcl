cd [file dirname [file normalize [info script]]]

# 1. 连接本地硬件服务器
puts "\[INFO\]: Connecting HW server..."
connect -url tcp:127.0.0.1:3121
puts "\[INFO\]: Success to connect server"
after 500

# 2. 先初始化 PSU / PLL 并释放 CSU PCAP 锁，确保后续加载 PL 比特流时 SEM 立即可独占 ICAPE3
puts "\[INFO\]: Initializing PSU & releasing CSU PCAP lock before FPGA config..."
set psu_init_file [file normalize "./bsp/psu_init.tcl"]
if {[file exists $psu_init_file]} {
    targets -set -nocase -filter {name =~ "*PSU*"}
    catch {rst -system}
    after 300
    source $psu_init_file
    psu_init
    catch {mwr 0xFFCA3008 [expr {[mrd -value 0xFFCA3008] & ~1}]}
    puts "\[SUCCESS\]: PSU initialized and CSU_PCAP_CTRL bit0 cleared!"
} else {
    puts "\[ERR\]: No psu_init.tcl found in ./bsp/"
    exit 1
}
after 200

# 3. 烧录 PL 比特流
puts "\[INFO\]: Programming PL Bitstream..."
targets -set -nocase -filter {name =~ "*PL*"}

set bit_file [file normalize "./bsp/top.bit"]
if {[file exists $bit_file]} {
    puts "\[INFO\]: Programming Bitstream File \[$bit_file\]"
    fpga $bit_file
    puts "\[SUCCESS\]: Bitstream programmed successfully!"
} else {
    puts "\[ERR\]: No top.bit found in ./bsp/"
    exit 1
}
after 300

# 4. 完成 PSU Post-Config、PS-PL 隔离解除与复位释放
targets -set -nocase -filter {name =~ "*PSU*"}
psu_post_config
psu_ps_pl_isolation_removal
psu_ps_pl_reset_config
catch {mwr 0xFFCA3008 [expr {[mrd -value 0xFFCA3008] & ~1}]}
after 300

# 4. 选择 Cortex-A53 #0 并释放复位
puts "\[INFO\]: Halting and resetting Cortex-A53 #0..."
targets -set -nocase -filter {name =~ "*Cortex-A53 #0*"}
catch {rst -processor}
after 500
catch {stop}
after 500
catch {configparams force-mem-access 1}

# 5. 下载 ELF 到 Cortex-A53 #0 并启动执行
set elf_file [file normalize "./cmake-build-debug-xilinx/application.elf"]
if {[file exists $elf_file]} {
    puts "\[INFO\]: Downloading ELF File \[$elf_file\]"
    dow $elf_file
    puts "\[SUCCESS\]: ELF downloaded! Starting execution..."
    con
} else {
    puts "\[ERR\]: No application.elf found!"
    exit 1
}

puts "\[ALL DONE\]: AXU9EG is now running!"
exit 0
