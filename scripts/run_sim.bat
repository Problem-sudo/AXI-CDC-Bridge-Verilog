@echo off
rem Runs the simulation with Icarus Verilog. Start it from the project folder:
rem     scripts\run_sim.bat
if not exist build mkdir build
set SRC=rtl/FIFO.v rtl/FIFO_memory.v rtl/two_ff_sync.v rtl/wptr_full.v rtl/rptr_empty.v rtl/reset_sync.v rtl/axis_cdc_bridge.v tb/axis_cdc_bridge_tb.v

echo === Correct design: every line must say PASS
iverilog -g2001 -DCDC_JITTER -o build/good.vvp %SRC% || exit /b 1
for %%P in ("10000 15000" "15000 10000" "10000 10000" "10000 10020" "3400 20000" "20000 3400" "7000 11000" "4000 5000") do (
  for /f "tokens=1,2" %%A in (%%P) do vvp -n build/good.vvp +WPER=%%A +RPER=%%B | findstr "RESULT ERROR"
)

echo === Designs with a bug added on purpose: these must say FAIL
for %%D in (BUG_FULL_CHECK BUG_READ_EMPTY) do (
  echo %%D
  iverilog -g2001 -D%%D -o build/bug.vvp %SRC% || exit /b 1
  vvp -n build/bug.vvp | findstr "RESULT"
)

echo === Binary pointer bug: hidden in normal simulation, found with CDC_JITTER
iverilog -g2001 -DBUG_BINARY_PTR -o build/bin.vvp %SRC% || exit /b 1
iverilog -g2001 -DBUG_BINARY_PTR -DCDC_JITTER -o build/binj.vvp %SRC% || exit /b 1
echo Normal simulation:
vvp -n build/bin.vvp +WPER=10000 +RPER=10000 | findstr "RESULT"
echo With CDC_JITTER:
vvp -n build/binj.vvp +WPER=10000 +RPER=10000 | findstr "RESULT"
