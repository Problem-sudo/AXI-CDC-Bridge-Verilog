# Vivado timing constraints. Periods are in ns.
create_clock -name wclk -period 4.000 [get_ports s_axis_aclk]
create_clock -name rclk -period 5.000 [get_ports m_axis_aclk]

# Gray pointers cross between clocks. Limit the delay AND the difference in
# delay between bits (skew) to one period of the sending clock.
set wg [get_cells -hier -filter {NAME =~ *wptr_full/wptr_reg*}]
set rg [get_cells -hier -filter {NAME =~ *rptr_empty/rptr_reg*}]
set ws [get_cells -hier -filter {NAME =~ *sync_w2r/q1_reg*}]
set rs [get_cells -hier -filter {NAME =~ *sync_r2w/q1_reg*}]
set_max_delay -datapath_only -from $wg -to $ws 4.000
set_max_delay -datapath_only -from $rg -to $rs 5.000
set_bus_skew  -from $wg -to $ws 4.000
set_bus_skew  -from $rg -to $rs 5.000

# Memory read: the data is stable long before the pointer arrives
set_max_delay -datapath_only -from [get_clocks wclk] -to [get_ports {m_axis_tdata[*] m_axis_tlast}] 5.000
set_false_path -from [get_ports aresetn]
