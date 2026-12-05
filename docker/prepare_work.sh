#!/bin/bash
# Build a runnable working copy of the upstream MATLAB code in $WORK (default /work).
# Upstream files under $SRC (/htdoa) are never modified; only the copies are patched:
#   * a header is prepended to each entry script: shims on the path, statistics pkg, headless
#     gnuplot figures, seeded RNG (env SEED)
#   * sim_main.m: 200 Monte Carlo runs per configuration -> env NMC; the per-trial plot_g() call in
#     Part C/D (pure visualisation inside the timed loop) is removed
#   * real_main.m: the first section (TDOA extraction from the raw wav recordings, which are not in
#     the repo but on OneDrive) is dropped - the bundled audio/{my,su}_tdoa*.mat it produces are used;
#     the solver loops run on an evenly spaced subset of NREAL experiments per case instead of all
#   * outputs/ is a fresh directory, so the authors' bundled outputs/*.mat stay intact in $SRC
set -e
SRC=${SRC:-/htdoa}; WORK=${WORK:-/work}
rm -rf "$WORK"; mkdir -p "$WORK/outputs"
cp "$SRC"/*.m "$SRC"/*.mat "$WORK/"
ln -s "$SRC/audio" "$WORK/audio"; ln -s "$SRC/displacement" "$WORK/displacement"
HDR='warning("off","all"); addpath("/htdoa/docker/shims"); pkg load statistics; graphics_toolkit("gnuplot"); set(0,"defaultfigurevisible","off"); s__=str2double(getenv("SEED")); rand("state",s__); randn("state",s__);'
{ echo "$HDR"; cat "$SRC/quick_start.m"; printf '\nprint(gcf, "/out/quick_start.png", "-dpng", "-r150");\nfprintf("[qs] RESULT ours: mic=%%.4f m off=%%.4g s dri=%%.4g conv_time=%%.2f s | [13]: mic=%%.4f m off=%%.4g s dri=%%.4g conv_time=%%.2f s\\n", my_su_err([6 7 8 11]), su_err([6 7 8 11]));\n'; } > "$WORK/quick_start_run.m"
{ echo "$HDR"; sed -e 's/for i=1:200/for i=1:str2double(getenv("NMC"))/' -e "/^ *plot_g(sg,'no')$/d" -e 's#^clc$##' "$SRC/sim_main.m"; } > "$WORK/sim_main_run.m"
{ echo "$HDR"; sed -n '/^%% Real-world experiment under various microphone number/,$p' "$SRC/real_main.m" |
  sed -e 's/for i=1:size(g_list,1)/for i=unique(round(linspace(1,size(g_list,1),min(size(g_list,1),str2double(getenv("NREAL"))))))/' -e 's#^clc$##'; } > "$WORK/real_main_run.m"
grep -c 'getenv("NMC")' "$WORK/sim_main_run.m" | grep -q 3
grep -c 'getenv("NREAL")' "$WORK/real_main_run.m" | grep -q 3
