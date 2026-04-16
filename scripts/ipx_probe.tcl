create_project -in_memory -part xc7a35tcsg324-1
add_files /raid/work/ghl_ip/axi_clk_wiz/rtl/axi_clk_wiz_phase_ctrl.v
ipx::package_project -root_dir /tmp/axi_clk_wiz_ip_probe -vendor user.org -library user -taxonomy /UserIP -import_files
set core [ipx::current_core]
puts "CORE=$core"
puts "HAS_SUPPORTED=[catch {set x [get_property supported_families $core]} err];VAL=$err"
puts "PROPS_START"
foreach p [lsort [list_property $core]] {
  if {[string match "*famil*" $p] || [string match "*arch*" $p]} {
    puts $p
  }
}
puts "PROPS_END"
set_property supported_families {spartanuplus Production} $core
puts "AFTER=[get_property supported_families $core]"
ipx::save_core $core
close_project
exit
