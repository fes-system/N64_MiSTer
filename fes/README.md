# FES port

This fork builds N64 for the FES DE25 against the FES MiSTer shell
(fes-system/fes ADR 0011). Upstream: https://github.com/MiSTer-devel/N64_MiSTer.
The `main` branch mirrors upstream; port work is on `fes`. Port files live
under `fes/`; edits to upstream files are marked `FES:` with their reason.

## Changes from upstream

- **Block RAM.** Agilex 5 has no two-clock or mixed-width true dual port, so
  `rtl/dpram.vhd` makes each instance name the shape it uses, and the data
  cache (`rtl/cpu_datacache.vhd`) is built from simple dual-port RAMs.
- **Quartus Pro.** The `mem` library is `work`, the clock-ratio generic of
  `n64top` is an integer, and the 64 x 64 multiplier is written as RTL.
- **ROM loading.** The shell sends files through `hps_io`, so `N64.sv` writes
  them into DDR (a port on `rtl/DDR3Mux.vhd`) and starts upstream's copy to
  SDRAM.
- **Video.** The core's native picture goes to the shell. MiSTer's scaler,
  effects and analogue output are not used.
- **RDRAM.** The core waits on every DDRAM read, so its `DDRAM_*` port goes on
  the board's FPGA-only LPDDR4; see `ddram.toml`.
- **SDRAM.** The chip's clock is `outclk_3` inverted, upstream's phase; see
  `sdram.toml`. A 32-bit write on channel 1 of `rtl/sdram.sv` is two WRITE
  commands on consecutive clocks. The first leaves the row open and the second
  closes it with auto precharge. Upstream asks for auto precharge on both, and
  the DE25's SDRAM takes no further command for a bank whose auto precharge has
  started, so it drops the second half of every word.
- **Audio.** The shell takes the core's samples in `clk_1x`. Upstream makes
  them in `clk_vid`, where a whole sample cannot cross without tearing, so the
  sample FIFO and DAC timing of `rtl/AI.vhd` run in `clk_1x` and step once for
  each `clk_vid` edge, which crosses as one bit. The samples and their rate are
  upstream's.
- **Error flags.** `rtl/n64top.vhd` keeps each error in a register in the
  clock that raises it. Upstream uses latches, which Quartus Pro analyses as
  combinational loops.
- **Video settings.** `rtl/VI_videoout.vhd` registers the PAL and fixed-blanks
  settings in `clk_1x` before they cross to `clk_vid`, so a register feeds each
  synchroniser. `port.sdc` bounds the multi-bit fields that cross with them.
  The FPS and error overlay switches pass through two `clk_vid` registers
  before they gate overlay pixels.
- **Video standard.** `N64.sv` samples the region choice in the 50 MHz block
  that retunes `clk_vid`. It passes through one more register (`region_s1`)
  before the block compares it, and `port.sdc` bounds its two bits.
- **Reviewed findings.** `signoff.toml` lists the Design Assistant findings
  that stay inside the core, each with the reason it is safe; the package gate
  refuses a build whose findings differ from it.
- **Pads.** The port declares `fes.gamepad.analog`, so the pad's left stick is
  the N64 stick (FES shapes it onto the console stick's octagon) and its D-pad
  the N64 D-pad, as upstream. The `jn` line gives a modern pad the usual
  layout: A on the bottom button and B on the left one, Z on either trigger or
  Select, and the C buttons on the right stick, with C Down also on the right
  button and C Left on the top one. A pad without a stick steers with its
  D-pad once `Swap Analog<->DPAD` is turned on in the core's settings.

## User-supplied files

The console's boot ROM (PIF) and games are not part of this repository.
