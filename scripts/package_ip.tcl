set repo_root /raid/work/ghl_ip/axi_clk_wiz
set ip_root   $repo_root/ip_repo/axi_clk_wiz_phase_ctrl_1_0

file mkdir $ip_root

create_project -in_memory -part xcsu10p-cmva361-1-e
add_files $repo_root/rtl/axi_clk_wiz_phase_ctrl.v

ipx::package_project \
    -root_dir $ip_root \
    -vendor ghl.local \
    -library user \
    -taxonomy /UserIP \
    -import_files

set core [ipx::current_core]

set_property name axi_clk_wiz_phase_ctrl $core
set_property display_name {AXI MMCM Phase Controller} $core
set_property description {AXI4-Lite fine phase-step controller for Xilinx/AMD Clocking Wizard MMCM dynamic phase shift ports.} $core
set_property vendor_display_name {GHL} $core
set_property company_url {https://github.com/GhlHub/axi_mmcm_phase_ctrl.git} $core
set_property supported_families {artix7 Production spartanuplus Production} $core

ipx::save_core $core
close_project
exit
