# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

MATLAB code and data for **Asynchronous Microphone Array Calibration using Hybrid TDOA Information** (IROS 2024,
arXiv 2403.05791). A sound source (speaker on a robot) emits K sound events; M asynchronous microphones with unknown
positions, time offsets and clock drift rates record them. The method builds a graph-SLAM-style nonlinear least squares
over hybrid TDOA measurements, TDOA-S (same microphone, consecutive events) and TDOA-M (same event, mic i vs mic 1),
plus odometry between events, and solves it by Gauss-Newton. Method "[13]" (baseline) uses TDOA-M + odometry only.
Errors are RMSE of microphone location (m), time offset (s) and clock drift (-), compared with the CRLB.

## Layout (all scripts in the root, no packages)

- `quick_start.m` - 8 mics at the corners of a 1 m cube, 8 sources, sigma_tdoa = 1e-4 s, initial-value noise 2 m; solves with our method and [13], plots init/result and prints the location errors.
- `sim_main.m` - simulations of the paper: Part A (M = 4,6,8,10; `sim1`), Part B (initial noise; `sim2`), Part C/D (TDOA noise 5e-5/1e-4/5e-4 s; `sim3` errors and `sim0` CRLBs), 200 Monte Carlo runs x 3 trajectories (`traj_id` 1-3: K = 8/10/14). Saves `outputs/sim*.mat`.
- `real_main.m` - first section extracts TDOAs from raw wavs `audio/<id>/arr<a>-<m>.wav` (NOT in the repo; OneDrive link in README) into `audio/{my,su}_tdoa<id>.mat` (bundled). Then real Part A (`real1`, mic number), Part B (`real2`, init noise) and Part C (`real3`, TDOA-noise cases A-E), over all mic combinations of 15 recordings with 3 x 6-mic arrays. Saves `outputs/real*.mat`.
- `DataAnalysis.m` - box plots / Table II from `outputs/*.mat` (the authors' results are bundled there).
- Core: `gt_generation.m` (synthetic ground truth + measurements), `sound_gen.m` (real-experiment graph from `audio/*.mat`, `displacement/*.mat` odometry, `dt.mat`), `sg_generation.m` (converts to the [13] formulation, label "su"), `init_generation1/2.m` (random / perturbed initial values), `GN_Solver.m` (Gauss-Newton, time-limited by `tic/toc`, fills `g.rec`), `compute_J.m`, `compute_error.m`, `compute_CRLB.m`, `high2low.m`/`low2high.m` (state packing), `any2s.m` (frame from 3 points), `tdoa_detection.m` (TDOA-noise estimate), `get_tdoa.m` (GCC-PHAT, needs `gccphat` - MATLAB Audio/Phased toolbox), `plot_g.m`.
- `g.rec` = `[i, f0, f, mic_err0, s_err0, mic_err, off_err, dri_err, s_err, t]`; the main scripts append total time, so columns 6/7/8 of `*.my_su_err` / `*.su_err` are mic / offset / drift RMSE.

Notes: the solver loops are wall-clock limited (`lim_t = 2` s per trial, `GN_t/10` inside `GN_Solver`), so results
depend on machine speed; a trial that does not converge in time is simply not recorded. MATLAB-only syntax used:
`sum(x,'all')` (sound_gen.m), `round(x,n)` (quick_start.m, DataAnalysis.m); `normrnd`/`quantile` need Octave's statistics package.

## Docker (GNU Octave 8.4, CPU only)

```bash
docker build --progress=plain -t osrr/aislab-sustech__hybrid-tdoa-calib:demo .
docker run --rm --name osrr_htdoa -v $PWD/out:/out osrr/aislab-sustech__hybrid-tdoa-calib:demo           # quick + sim (NMC=5) + real (NREAL=20)
docker run --rm --name osrr_htdoa -e NMC=20 -e NREAL=40 -e PARTS="sim" -v $PWD/out:/out osrr/aislab-sustech__hybrid-tdoa-calib:demo
```

- `docker/prepare_work.sh` - copies the sources to `/work` and makes patched copies of the entry scripts (`*_run.m`): shims on the path, statistics package, headless gnuplot, seeded RNG, `NMC` Monte Carlo runs instead of 200, real experiments on an evenly spaced subset of `NREAL` cases, raw-wav TDOA extraction section skipped (uses bundled `audio/*.mat`). Upstream files are never edited.
- `docker/shims/` - `sum.m` (`'all'`), `round.m` (digits argument).
- `docker/summarize.m` - medians of mic/offset/drift errors per configuration for this run vs the authors' `outputs/*.mat`, and CRLB vs paper Table II.
- `docker/run_demo.sh` - runs everything, writes logs, `.mat` results and `quick_start.png` to `/out`, prints `[demo] RESULT: PASS|FAIL`.

<!-- osrr-prebuilt-image -->
- Prebuilt image (instead of building): the fork's GitHub Actions workflow (`.github/workflows/osrr-docker.yml`)
  builds this Dockerfile on every push to `osrr-replication` and publishes it as a public package (linux/amd64):
  `docker pull ghcr.io/opensourceroboticsrepos/aislab-sustech__hybrid-tdoa-calib:demo`
  `docker tag ghcr.io/opensourceroboticsrepos/aislab-sustech__hybrid-tdoa-calib:demo osrr/aislab-sustech__hybrid-tdoa-calib:demo`
  then use the same `docker run` command as above. The demo itself still runs locally (data/GPU as noted above).
