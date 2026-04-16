read_verilog /raid/work/ghl_ip/axi_clk_wiz/rtl/axi_clk_wiz_phase_ctrl.v
synth_design -top axi_clk_wiz_phase_ctrl -part xcsu10p-cmva361-1-e -mode out_of_context
report_utilization -hierarchical -file /tmp/axi_clk_wiz_phase_ctrl_spartanuplus_util.rpt
report_utilization -file /tmp/axi_clk_wiz_phase_ctrl_spartanuplus_util_flat.rpt
exit
