# N64 (fes-system/N64_MiSTer, branch fes), built as mister.n64. The DE25 MiSTer
# shell builds the core's two PLLs as their own IOPLLs: pll (clk_1x, clk_93,
# clk_2x and the SDRAM pin's clock), and pll2 (clk_vid) as one HVIO IOPLL that
# pll_cfg retunes between NTSC, PAL and MPAL.

# The SDRAM controller's reset: the PLL lock enters clk_1x through init_sync,
# whose first register is the synchroniser's (the fork's rtl/sdram.sv).
set n64_init_sync [get_registers -nowarn "${base}|emu|sdram|init_sync\[0\]"]
if {[get_collection_size $n64_init_sync] != 1} {error "mister.n64 SDRAM init synchroniser changed"}
set_false_path -to $n64_init_sync

# The video standard: the CLK_50M block samples region (clk_1x) into regiond,
# then regiond2, before it drives pll_cfg; a torn sample only restarts the
# switch, which reads regiond2 four clocks later.
set n64_regiond [get_registers -nowarn "${base}|emu|*regiond\[*\]"]
if {[get_collection_size $n64_regiond] < 1 || [get_collection_size $n64_regiond] > 2} {
    error "mister.n64 video standard synchroniser changed"
}
set_false_path -to $n64_regiond
