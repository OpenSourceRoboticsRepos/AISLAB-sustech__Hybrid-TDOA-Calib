# Hybrid-TDOA-Calib (IROS 2024): asynchronous microphone array calibration with hybrid
# TDOA-S/TDOA-M + odometry graph SLAM (Gauss-Newton), MATLAB code run in GNU Octave 8.4.
#
# Build:   docker build --progress=plain -t osrr/aislab-sustech__hybrid-tdoa-calib:demo .
#
# Default demo (headless, self-terminating, CPU only):
#   1. quick_start.m  - 8-mic cube scenario, our method vs method [13], figure -> /out/quick_start.png
#   2. sim_main.m     - Parts A (mic number), B (initial noise), C/D (TDOA noise + CRLB), NMC Monte
#                       Carlo runs per configuration and trajectory (paper: 200)
#   3. real_main.m    - real-world experiments on the bundled per-recording TDOA files audio/*.mat,
#                       NREAL experiments per case (subset of all mic combinations)
#   4. docker/summarize.m - median errors (mic position, offset, drift) vs CRLB, paper Table II and
#                       the authors' bundled outputs/*.mat. Ends with "[demo] RESULT: PASS|FAIL".
#          docker run --rm --name osrr_htdoa -v $PWD/out:/out osrr/aislab-sustech__hybrid-tdoa-calib:demo
#          docker run --rm --name osrr_htdoa -e NMC=20 -e NREAL=40 -e PARTS="quick sim real" -v $PWD/out:/out osrr/aislab-sustech__hybrid-tdoa-calib:demo
#
# Upstream files are not modified: docker/prepare_work.sh makes patched copies in /work;
# MATLAB-only functions (sum(x,'all'), round(x,n)) are provided by docker/shims.
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        octave octave-statistics gnuplot-nox fonts-freefont-otf ghostscript \
    && rm -rf /var/lib/apt/lists/*

COPY . /htdoa
WORKDIR /htdoa
RUN chmod +x /htdoa/docker/*.sh

ENV NMC=5 NREAL=20 SEED=1 PARTS="quick sim real"
CMD ["/htdoa/docker/run_demo.sh"]
