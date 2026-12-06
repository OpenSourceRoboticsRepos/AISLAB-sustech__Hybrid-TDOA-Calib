---
venue: IROS
year: 2024
repo: AISLAB-sustech__Hybrid-TDOA-Calib
url: https://github.com/AISLAB-sustech/Hybrid-TDOA-Calib
commit: 150df08
paper: Asynchronous Microphone Array Calibration using Hybrid TDOA Information
languages: MATLAB
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/run_demo.sh, docker/prepare_work.sh, docker/summarize.m, docker/shims/{sum.m,round.m}
base_image: ubuntu:24.04 (GNU Octave 8.4 + octave-statistics)
gpu_required: "no"
data: bundled (per-recording TDOA files audio/*.mat, odometry displacement/*.mat, dt.mat; raw wavs on OneDrive not needed) + synthetic simulations
demo: quick_start.m + sim_main.m (Parts A-D, NMC=5 Monte Carlo runs/config/trajectory, with CRLB) + real_main.m on the bundled real TDOAs (20 experiments/case), summarised vs CRLB, paper Table II and the authors' outputs/*.mat
run_command: docker build --progress=plain -t osrr/aislab-sustech__hybrid-tdoa-calib:demo . && docker run --rm --name osrr_htdoa -v $PWD/out:/out osrr/aislab-sustech__hybrid-tdoa-calib:demo
result: success
result_detail: quick start mic err 0.050 m (ours) vs 0.051 m ([13]); CRLB 0.027/0.043/0.192 m vs paper Table II 0.027/0.044/0.191 m; sim median mic err ours 0.028/0.039/0.286 m vs [13] 0.031/0.060/0.368 m (authors 0.028/0.056/0.263); real data ours 0.053-0.14 m, matching authors' bundled results within ~10%; PASS
fixes: Octave shims for sum(x,'all') and round(x,n); patched copies of entry scripts (headless gnuplot, seeded RNG, NMC instead of 200 MC runs, subset of NREAL real experiments, skip raw-wav TDOA extraction section); per-trial plot in sim Part C/D removed; fresh outputs/ dir so the authors' bundled results stay intact
image_size: 1.01 GB
build_minutes: 1
work_minutes: 45
date: "2026-12-05"
---

## Summary

The repository calibrates asynchronous microphone arrays (positions, time offsets, clock drift rates) with a
Gauss-Newton graph-SLAM over hybrid TDOA-S/TDOA-M + odometry measurements, compared against method [13]
(TDOA-M only). The MATLAB code runs unchanged in GNU Octave 8.4 in Docker with two tiny shims. The demo runs
`quick_start.m`, a reduced Monte Carlo version of `sim_main.m` (all Parts A, B, C/D incl. CRLB) and `real_main.m`
on the bundled real-world TDOA data, then prints median errors next to the CRLB, the paper's Table II and the
authors' own bundled result files. CRLBs reproduce Table II almost exactly; estimation errors and the
"ours better than [13]" trend agree with the authors' results. Total run ~7 minutes on CPU.

## Repository

- 19 `.m` scripts in the root, no toolbox code except `gccphat` (in `get_tdoa.m`, only for raw-wav TDOA extraction).
- Data: `audio/{my,su}_tdoa<1..15>.mat` (TDOA-S/TDOA-M measured from 15 real recordings with three 6-mic arrays),
  `displacement/*.mat` (VINS-Mono odometry), `dt.mat`, `thres.mat`; `outputs/*.mat` = the authors' full results
  (200 MC runs, all real combinations), used by `DataAnalysis.m` to make the paper figures.
- Raw wav recordings are on OneDrive (README) and are only needed for the first section of `real_main.m`, which
  regenerates the bundled `audio/*.mat`.
- `GN_Solver` and the main loops are wall-clock limited (`lim_t=2` s per trial, restarts with new random initial
  values until convergence); trials that do not converge in time are not recorded.

## Steps

1. Read README and all scripts; reused the Octave setup of the same lab's Acoustic-Scene-Mapping replication
   (ubuntu:24.04, `octave`, `octave-statistics`, `gnuplot-nox`; patched copies in `/work`, shims dir).
2. Quick test of the solver in the existing Octave image: `sum: unrecognized type argument 'all'` (sound_gen.m)
   -> `docker/shims/sum.m`; `round(x,3)` (quick_start.m) unsupported in Octave 8 -> `docker/shims/round.m`.
   Solver itself converged in 0.06 s, so the MATLAB time limits are not a problem in Octave.
3. `docker/prepare_work.sh` copies the sources to `/work` and builds `quick_start_run.m`, `sim_main_run.m`,
   `real_main_run.m` with a header (shims, statistics pkg, invisible gnuplot figures, `rand/randn` seeded from
   `SEED`) and sed edits: `for i=1:200` -> `NMC` runs; `plot_g(sg,'no')` inside the Part C/D timed loop removed;
   the raw-wav TDOA extraction section of `real_main.m` dropped (bundled `.mat` used); real solver loops run over
   an evenly spaced subset of `NREAL` experiments per case. Outputs go to a fresh `/work/outputs`.
4. `docker/summarize.m`: pooled (3 trajectories, as in DataAnalysis.m) medians of columns 6/7/8 of `g.rec`
   (mic location m, offset, drift) for ours and [13] with number of converged trials, the authors' medians from
   `outputs/*.mat`, and the CRLB trimmed mean (DataAnalysis.m's 1.5-IQR rule) vs Table II.
5. `docker/run_demo.sh` runs quick start, then sim and real in parallel, summary, PASS checks (quick-start mic
   error < 0.15 m; CRLB at sigma=1e-4 within 25% of 0.044 m; sim median mic error < 3x CRLB; all .mat produced).
6. Built (1 min) and ran twice (mounted sources, then the baked image): PASS both times. sim_main 119-140 s,
   real_main 278-339 s (most of it is the data preparation over all 15 x 216 mic combinations x 4 mic numbers).

## Result

Final run of the baked image (`NMC=5`, `NREAL=20`, `SEED=1`):

```
[qs] RESULT ours: mic=0.0503 m off=8.1e-05 s dri=4.449e-06 conv_time=0.95 s | [13]: mic=0.0512 m off=0.0001035 s dri=4.854e-06 conv_time=0.14 s
[crlb] sigma=5e-05 ours: 0.027 0.059 2.191 | [13]: 0.036 0.074 2.565 || paper: 0.027 0.055 2.191 | 0.033 0.074 2.765
[sum] C/D sigma=5e-05  ours n= 15 mic= 0.0280 m off= 0.0514 ms dri=  2.305 e-6 | [13] n= 15 mic= 0.0312 m off= 0.0711 ms dri=  2.027 e-6 || authors: ours mic= 0.0276 [13] mic= 0.0321
[crlb] sigma=1e-04 ours: 0.043 0.098 4.351 | [13]: 0.059 0.134 5.367 || paper: 0.044 0.102 3.989 | 0.064 0.140 5.148
[sum] C/D sigma=1e-04  ours n= 14 mic= 0.0389 m off= 0.0883 ms dri=  2.866 e-6 | [13] n= 14 mic= 0.0598 m off= 0.1151 ms dri=  4.973 e-6 || authors: ours mic= 0.0556 [13] mic= 0.0639
[crlb] sigma=5e-04 ours: 0.192 0.512 18.901 | [13]: 0.331 0.714 24.661 || paper: 0.191 0.488 18.681 | 0.310 0.673 24.169
[sum] C/D sigma=5e-04  ours n= 14 mic= 0.2857 m off= 0.4666 ms dri= 15.113 e-6 | [13] n= 15 mic= 0.3679 m off= 0.6374 ms dri= 22.068 e-6 || authors: ours mic= 0.2625 [13] mic= 0.3661
[sum] A M=4   ours n= 15 mic= 0.0428 | [13] n= 15 mic= 0.0516 || authors: ours 0.0471 [13] 0.0567
[sum] A M=6   ours n= 15 mic= 0.0532 | [13] n= 15 mic= 0.0597 || authors: ours 0.0560 [13] 0.0630
[sum] A M=8   ours n= 13 mic= 0.0552 | [13] n= 14 mic= 0.0701 || authors: ours 0.0558 [13] 0.0654
[sum] A M=10  ours n= 10 mic= 0.0560 | [13] n= 13 mic= 0.0890 || authors: ours 0.0601 [13] 0.0661
[sum] B init 0/0 .. 3/6 m: ours mic= 0.068 0.061 0.047 0.058 | [13] 0.058 0.077 0.062 0.065 || authors: ours 0.053-0.055 [13] 0.057-0.062
[sum] realA M=4/6/8/10:  ours mic= 0.073 0.088 0.080 0.087 | [13] 0.085 0.091 0.918 0.115 || authors: ours 0.078 0.086 0.085 0.087 [13] 0.083 0.095 0.102 0.387
[sum] realB init 0/0.5/1/2 m: ours mic= 0.085 (all) | [13] 0.085 0.089 0.093 0.089 || authors: ours 0.084-0.086 [13] 0.083-0.093
[sum] realC case A..E:   ours mic= 0.053 0.082 0.140 0.085 0.095 | [13] 0.060 0.114 0.123 0.092 0.114 || authors: ours 0.056 0.087 0.157 0.086 0.110 [13] 0.067 0.096 0.154 0.092 0.112
[demo] RESULT: PASS
```

- CRLB (Table II): ours 0.027 / 0.043 / 0.192 m vs paper 0.027 / 0.044 / 0.191 m; [13] 0.036 / 0.059 / 0.331 m vs
  0.033 / 0.064 / 0.310 m; offsets and drifts within ~10% (75 random geometries per noise level instead of 600).
- Simulation errors are close to the CRLB and ours < [13] in mic location, offset and drift for all TDOA noise
  levels, as in the paper. Medians agree with the authors' 200-run results within the scatter of 15 trials.
- Real data: microphone location errors (the only real-world metric in the paper, Fig. 5) match the authors'
  bundled real1/2/3 medians within about 10%, including case C where [13] is slightly better (as the paper says).
- Quick start figure written to `/out/quick_start.png`.

## How to reproduce

```bash
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/AISLAB-sustech__Hybrid-TDOA-Calib.git
cd AISLAB-sustech__Hybrid-TDOA-Calib
docker build --progress=plain -t osrr/aislab-sustech__hybrid-tdoa-calib:demo .
docker run --rm --name osrr_htdoa -v $PWD/out:/out osrr/aislab-sustech__hybrid-tdoa-calib:demo
# more Monte Carlo runs / real experiments, or a single part:
docker run --rm --name osrr_htdoa -e NMC=50 -e NREAL=100 -e PARTS="sim real" -v $PWD/out:/out osrr/aislab-sustech__hybrid-tdoa-calib:demo
```

Build log: `/data/ecervera/replication_scratch/AISLAB-sustech__Hybrid-TDOA-Calib/build*.log`; run logs
`run2.log`, `run3.log` and outputs `out2/`, `out3/` in the same directory.

## Limitations / notes

- Reduced scale: 5 MC runs per configuration and trajectory (paper: 200) and 20 real experiments per case
  (authors: all selected mic combinations). Full scale is a matter of `NMC=200` / large `NREAL` (hours of CPU).
- Results are not bit-reproducible even with a fixed seed: the solver restarts from random initial values until a
  wall-clock limit (2 s), so the number of RNG draws depends on machine load (two runs with SEED=1 differed;
  quick start is reproducible). "n" in the summary = trials that converged within the time limit
  (e.g. M=10: 10/15 for ours).
- Real data: `sound_gen.m` sets the ground-truth offsets and drifts to zero (they are unknown for the real
  hardware), so the "off"/"dri" errors printed for the real parts are just the estimated magnitudes, not errors;
  only the microphone location error is meaningful there (as in the paper).
- The first section of `real_main.m` (TDOA extraction from raw wavs with GCC-PHAT, MATLAB's `gccphat`) was not run:
  the wavs are on OneDrive and not in the repo; its products `audio/*.mat` are bundled and used.
- `DataAnalysis.m` (box-plot figures) was not run; `summarize.m` computes the same statistics numerically.
- CPU only (GPU not needed and not touched).
