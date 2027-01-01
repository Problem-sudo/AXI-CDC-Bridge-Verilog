# Study guide

Learn these well enough to answer without notes before putting the project on a resume.

## Order of study
1. **`two_ff_sync.v`, `reset_sync.v`**: draw two flip-flops in a row.
2. **`wptr_full.v`, `rptr_empty.v`**: take a 4-deep FIFO on paper. Write 4 words,
   read 4, write 1. Write down binary pointer, Gray pointer, full and empty each time.
3. **`FIFO.v`, `FIFO_memory.v`**: how the blocks connect.
4. **`axis_cdc_bridge.v`**: how full and empty become `tready` and `tvalid`.
5. **`axis_cdc_bridge_tb.v`**: how sent data is saved and compared.
6. **Waveform**: run with `+VCD` and follow one word from input to output.

**Make it yours:** rewrite the two pointer modules from memory, then add a feature.

## Verilog used here
| Code | Meaning |
|---|---|
| `{wbin, wptr} <= {wbin_next, wgray_next};` | Update two registers together |
| `(bin >> 1) ^ bin` | Binary to Gray code |
| `rinc & ~rempty` | Read only when not empty. Adds 1 or 0 to the pointer |
| `` `ifdef CDC_JITTER `` | This code is used only when `CDC_JITTER` is defined |
| `(* ASYNC_REG = "TRUE" *)` | Message to Vivado: these are synchronizer flip-flops |
| `(* DONT_TOUCH = "TRUE" *)` | Message to Vivado: do not merge or remove this register |
| `$value$plusargs("WPER=%d", wper)` | Read an option from the command line (testbench only) |

## Interview questions
- **What does the project do?** It moves an AXI4-Stream from one clock to another
  unrelated clock without losing, repeating or reordering data.
- **What is metastability?** If data changes very close to the clock edge, a flip-flop
  can take extra time to settle to 0 or 1.
- **Does a two-flop synchronizer remove it?** No. It gives one clock cycle to settle,
  so failure becomes very unlikely.
- **Why Gray code?** Only one bit changes at a time. If it is sampled while changing,
  you get the old or the new pointer, and both are safe.
- **Why one extra pointer bit?** When the addresses are equal, it tells full from empty.
- **When is it empty?** Next read Gray pointer equals the synchronized write pointer.
- **When is it full?** Next write Gray pointer equals the synchronized read pointer
  with its top two bits inverted.
- **The synchronized pointer is late. Is that a problem?** No. The FIFO may look full or
  empty a little longer than it really is. It only waits, it never loses data.
- **What is the AXI handshake?** Data moves on a clock edge when `tvalid` and `tready`
  are both 1. Once `tvalid` is 1, it and the data must stay until `tready`.
- **Why store `tlast` in the FIFO?** It belongs to its data word, so both must cross together.
- **Why the reset synchronizer?** Reset can start any time, but must end on a clock edge
  so all flip-flops leave reset together.
- **Why must the depth be a power of two?** Otherwise several Gray bits change at wrap-around.
- **Why not `set_false_path` on the pointers?** It allows unlimited delay difference
  between bits, so two different pointer changes could mix.
- **Why did normal simulation miss the binary pointer bug?** Normal simulation has no
  metastability, so all bits always arrive together.
- **What problem did Vivado have?** See `reports/vivado.md`.

## Ideas to extend it
- Add `almost_full` and `almost_empty`.
- Add `tkeep` (byte valid bits).
- Run it on an FPGA board.
