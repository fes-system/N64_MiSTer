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
  `sdram.toml`.

- **Pads.** FES sends the buttons of a SNES-style pad and no analog stick yet,
  so `Swap Analog<->DPAD` is on by default and `jn` puts Z on Select, C Down on
  X and C Left on Y. C Up and C Right have no pad button.

## User-supplied files

The console's boot ROM (PIF) and games are not part of this repository.
