# Vivado results

Vivado 2018.2, xc7a35tcpg236-1, out-of-context, place and route.
Write clock 4 ns (250 MHz), read clock 5 ns (200 MHz).
Run again with: `vivado -mode batch -source scripts/vivado.tcl`

| Check | Result |
|---|---|
| Worst setup slack | +0.750 ns (met) |
| Worst hold slack | +0.099 ns (met) |
| Write pointer skew (limit 4 ns) | 0.870 ns |
| Read pointer skew (limit 5 ns) | 0.954 ns |
| Pointer bits covered by the constraints | 5 of 5, both directions |
| LUTs / registers | 50 / 46 |

## Problem found and fixed
In the first version of this project, Vivado merged the top bit of each Gray pointer
with the top bit of the binary pointer, because the two are always equal. The
constraints look for the Gray pointer registers by name, so they missed that bit:
only 4 of 5 bits were covered. `DONT_TOUCH` on `wptr` and `rptr` keeps the
registers separate, so all 5 bits are covered.

## Remaining warnings
`report_cdc` gives two CDC-6 warnings (several bits crossing together). This is
expected: the pointers are Gray coded, and their delay and skew are limited.
