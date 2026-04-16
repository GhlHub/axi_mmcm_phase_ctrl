read_verilog /raid/work/ghl_ip/axi_clk_wiz/rtl/axi_clk_wiz_phase_ctrl.v
synth_design -top axi_clk_wiz_phase_ctrl -part xc7a35tcsg324-1 -mode out_of_context
report_utilization -hierarchical -file /tmp/axi_clk_wiz_phase_ctrl_util.rpt
report_utilization -file /tmp/axi_clk_wiz_phase_ctrl_util_flat.rpt
exit
