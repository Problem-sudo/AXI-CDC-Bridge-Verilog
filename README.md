# AXI4-Stream CDC Bridge (Verilog)

Moves an AXI4-Stream from one clock to another, unrelated clock without losing,
repeating or reordering data. Written in plain Verilog-2001.

It extends my [Asynchronous FIFO](https://github.com/Problem-sudo/Asynchronous-FIFO)
with AXI4-Stream ports, a reset synchronizer, a self-checking testbench and FPGA
timing constraints.

```mermaid
flowchart LR
  S["AXI stream in<br/>s_axis_aclk"] --> WP["Write pointer<br/>+ full"] --> M[("FIFO memory<br/>16 x 33")] --> O["AXI stream out<br/>m_axis_aclk"]
  RP["Read pointer<br/>+ empty"] --> M
  WP -- Gray code --> S1["2 flip-flops"] --> RP
  RP -- Gray code --> S2["2 flip-flops"] --> WP
```

## How it works
1. A word enters when `s_axis_tvalid` and `s_axis_tready` are both 1. `tready` is "not full".
2. `tdata` and `tlast` are stored together in the FIFO memory.
3. Each pointer is changed to Gray code and crosses to the other clock through two flip-flops.
4. `m_axis_tvalid` is "not empty". A word leaves when `m_axis_tready` is also 1.

## Files
| File | Purpose |
|---|---|
| `rtl/axis_cdc_bridge.v` | Top module: AXI4-Stream ports around the FIFO |
| `rtl/FIFO.v` | Connects memory, pointers and synchronizers |
| `rtl/FIFO_memory.v` | Dual-clock memory |
| `rtl/wptr_full.v`, `rtl/rptr_empty.v` | Pointers, full and empty flags |
| `rtl/two_ff_sync.v` | Two flip-flop synchronizer |
| `rtl/reset_sync.v` | Reset starts at once, ends on a clock edge |
| `tb/axis_cdc_bridge_tb.v` | Self-checking testbench |
| `constraints/`, `scripts/`, `reports/` | Vivado constraints, run scripts, results |
| `docs/STUDY_GUIDE.md` | Explanation and interview questions |

## Results
| Check | Result |
|---|---|
| Simulation (Icarus Verilog) | 80 of 80 runs pass: 8 clock ratios x 5 seeds, with and without the metastability model. At least 7,000 words checked in each run |
| Vivado 2018.2, Artix-7 (out-of-context, routed) | Meets 250 MHz write and 200 MHz read clocks, +0.750 ns worst setup slack. 50 LUTs, 46 registers. See `reports/vivado.md` |

### A bug that normal simulation cannot see
I added three bugs on purpose and ran each one 40 times.

| Bug added | Found by normal simulation | Found with metastability model |
|---|---|---|
| Binary pointer instead of Gray code | **0 of 40** | **19 of 40** |
| Wrong full check | 40 of 40 | 40 of 40 |
| Reading while empty | 40 of 40 | 40 of 40 |

In real hardware, a bit that changes close to the clock edge can be captured as its
old or new value. Normal simulation never shows this. With `CDC_JITTER` defined,
`two_ff_sync.v` picks old or new randomly for any bit that changed in the last 1.5 ns.
With a binary pointer, several bits change together, so a wrong pointer value can be
captured. `tvalid` then drops before `tready`, which breaks the AXI rule.

## Run it
**Simulation (Windows, [Icarus Verilog](https://bleyer.org/icarus/)):** run `scripts\run_sim.bat` from the project folder.

**Waveform:** after that, run `vvp build/good.vvp +VCD` and open `wave.vcd` in GTKWave.

**Vivado simulation:** add `rtl/` as design sources and `tb/` as a simulation source,
set `axis_cdc_bridge_tb` as top, then use *Run All*.

**Vivado timing and CDC reports:** `vivado -mode batch -source scripts/vivado.tcl`

## Limits
- Not tested on a board yet.
- The metastability model is a simple simulation aid, not a proof.
- FIFO depth is a power of two, minimum 4. One reset clears both sides and drops stored data.

## References
- [VLSI Verify: Asynchronous FIFO](https://vlsiverify.com/verilog/verilog-codes/asynchronous-fifo/)
