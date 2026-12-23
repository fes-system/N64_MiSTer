# N64 (fes-system/N64_MiSTer, branch fes), built as mister.n64. The DE25 MiSTer
# shell builds the core's two PLLs as their own IOPLLs: pll (clk_1x, clk_93,
# clk_2x and the SDRAM pin's clock), and pll2 (clk_vid) as one HVIO IOPLL that
# pll_cfg retunes between NTSC, PAL and MPAL.

# The SDRAM controller's reset: the PLL lock enters clk_1x through init_sync,
# whose first register is the synchroniser's (the fork's rtl/sdram.sv).
set n64_init_sync [get_registers -nowarn "${base}|emu|sdram|init_sync\[0\]"]
if {[get_collection_size $n64_init_sync] != 1} {error "mister.n64 SDRAM init synchroniser changed"}
set_false_path -to $n64_init_sync

# The video standard: the CLK_50M block takes region (clk_1x, a menu option)
# through region_s1 and regiond before it compares and uses it. CLK_50M is the
# PLL's own reference, so the path is cut here and its two bits are bounded as
# the video-out fields below are. A torn sample only restarts the switch, which
# reads regiond2 at least two clocks later.
set n64_region [get_registers -nowarn "${base}|emu|region_s1\[*\]"]
if {[get_collection_size $n64_region] != 2} {
    error "mister.n64 video standard synchroniser changed"
}
set n64_region_launches [get_registers -nowarn "${base}|emu|*"]
set_false_path -to $n64_region
set_net_delay -max 10.000 -from $n64_region_launches -to $n64_region
set_data_delay 10.000 -from $n64_region_launches -to $n64_region
set_max_skew 5.000 -from $n64_region_launches -to $n64_region

# VI_videoout_async passes its settings record (clk_1x to clk_vid) through a
# three-stage per-bit synchroniser (videoout_settings_s2), and its report and
# line request records back (clk_vid to clk_1x) through videoout_reports_s1 and
# videoout_request_s1. The shell runs pll and pll2 as asynchronous groups, so
# every multi-bit field of those records is bounded here as the shell bounds
# its own bundles: physical net and data delay, and a skew under the faster
# side's period (clk_1x, 16 ns), so a field's bits reach the first stage within
# one capture edge of each other. The launch side is any register in the core,
# so a fit that names or duplicates a source differently is still bounded.
set n64_async "${base}|emu|n64top|iVI|iVI_videoout|ivi_videoout_async"
set n64_launches [get_registers -nowarn "${base}|emu|*"]
# Fields the first fit kept must be there; the rest are bounded when synthesis
# keeps them.
foreach {field required} {
    videoout_settings_s2.CROPVERTICAL 1 videoout_settings_s2.VI_V_SYNC 1
    videoout_settings_s2.VI_H_SYNC_LENGTH 1 videoout_settings_s2.VI_V_VIDEO_START 1
    videoout_settings_s2.VI_V_VIDEO_END 1 videoout_settings_s2.VI_HSYNC_WIDTH 1
    videoout_settings_s2.VI_VSYNC_WIDTH 1
    videoout_settings_s2.CTRL_TYPE 0 videoout_settings_s2.videoSizeY 0
    videoout_settings_s2.VI_H_VIDEO_START 0 videoout_settings_s2.VI_H_VIDEO_END 0
    videoout_reports_s1.VI_CURRENT 0 videoout_request_s1.lineInNext 0
    videoout_request_s1.lineDisp 0 videoout_request_s1.xpos 0
} {
    set captures [get_registers -nowarn "${n64_async}|${field}\[*\]"]
    if {[get_collection_size $captures] == 0} {
        if {$required} {
            error "mister.n64 video-out field $field changed"
        }
        continue
    }
    set_net_delay -max 10.000 -from $n64_launches -to $captures
    set_data_delay 10.000 -from $n64_launches -to $captures
    set_max_skew 5.000 -from $n64_launches -to $captures
}
