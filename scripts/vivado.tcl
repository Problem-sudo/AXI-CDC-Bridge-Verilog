# vivado -mode batch -source scripts/vivado.tcl   (run from the project root)
# Synthesizes, implements out-of-context, and writes CDC / timing reports.
set part xc7a35tcpg236-1            ;# Basys-3; change to your board
file mkdir reports
read_verilog [glob rtl/*.v]
read_xdc -mode out_of_context constraints/axis_cdc_bridge.xdc
synth_design -top axis_cdc_bridge -part $part -mode out_of_context
opt_design
place_design
route_design
report_cdc -details       -file reports/vivado_cdc.rpt
report_bus_skew           -file reports/vivado_bus_skew.rpt
report_timing_summary     -file reports/vivado_timing.rpt
report_utilization        -file reports/vivado_util.rpt
