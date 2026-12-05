#!/bin/bash
# Headless Hybrid-TDOA-Calib demo (see Dockerfile header). Logs/figures/.mat results go to /out.
# Env: NMC (Monte Carlo runs per sim configuration and trajectory), NREAL (real experiments per case),
#      SEED, PARTS (subset of "quick sim real"; sim and real run in parallel)
set -o pipefail
OUT=${OUT:-/out}; mkdir -p "$OUT"
NMC=${NMC:-5}; NREAL=${NREAL:-20}; SEED=${SEED:-1}; PARTS=${PARTS:-"quick sim real"}
export NMC NREAL SEED
/htdoa/docker/prepare_work.sh || { echo "[demo] RESULT: FAIL (prepare)"; exit 1; }
cd /work
fail=0
if [[ $PARTS == *quick* ]]; then
  echo "[demo] quick_start.m (8 mics, 8 sources, sigma_tdoa=1e-4 s, init noise 2 m)"
  octave-cli -W quick_start_run.m > "$OUT/quick_start.log" 2>&1
  grep '^\[qs\]' "$OUT/quick_start.log" || { echo "[demo] quick_start failed:"; tail -5 "$OUT/quick_start.log"; fail=1; }
fi
pids=()
if [[ $PARTS == *sim* ]]; then
  echo "[demo] sim_main.m with NMC=$NMC runs per configuration (paper: 200) ..."
  ( t0=$(date +%s); octave-cli -W sim_main_run.m > "$OUT/sim_main.log" 2>&1; echo "[demo] sim_main.m exit=$? in $(( $(date +%s)-t0 )) s" ) & pids+=($!)
fi
if [[ $PARTS == *real* ]]; then
  echo "[demo] real_main.m on bundled audio/*.mat TDOAs, NREAL=$NREAL experiments per case ..."
  ( t0=$(date +%s); octave-cli -W real_main_run.m > "$OUT/real_main.log" 2>&1; echo "[demo] real_main.m exit=$? in $(( $(date +%s)-t0 )) s" ) & pids+=($!)
fi
for p in "${pids[@]}"; do wait "$p"; done
cp -f outputs/*.mat "$OUT/" 2>/dev/null
octave-cli -W /htdoa/docker/summarize.m 2>&1 | grep -E '^\[(sum|crlb)\]' | tee "$OUT/summary.txt"

# PASS criteria: every requested part produced its outputs; our method's median mic. error in the
# quick start and in sim Part C/D (sigma=1e-4) is within 3x of the corresponding CRLB / paper value,
# and our CRLB at sigma=1e-4 is within 25% of the paper's Table II value (0.044 m).
if [[ $PARTS == *quick* ]]; then
  awk '/^\[qs\]/{ if ($5+0 > 0.15 || $5 == "") bad=1 } END{exit bad}' FS='[= ]+' "$OUT/quick_start.log" 2>/dev/null || fail=1
fi
if [[ $PARTS == *sim* ]]; then
  for f in sim0 sim1 sim2 sim3; do [ -f outputs/$f.mat ] || { echo "[demo] missing $f.mat"; fail=1; }; done
  awk '/^\[crlb\] sigma=1e-04/{ split($0,a,"ours: "); split(a[2],b," "); c=b[1]+0; ok=(c>0.033 && c<0.055) } END{exit !ok}' "$OUT/summary.txt" || { echo "[demo] CRLB check failed"; fail=1; }
  awk '/^\[sum\] C\/D sigma=1e-04/{ match($0,/ours n= *[0-9]+ mic= *[0-9.]+/); s=substr($0,RSTART,RLENGTH); sub(/.*mic= */,"",s); ok=(s+0 < 3*0.044) } END{exit !ok}' "$OUT/summary.txt" || { echo "[demo] sim error check failed"; fail=1; }
fi
if [[ $PARTS == *real* ]]; then
  for f in real1 real2 real3; do [ -f outputs/$f.mat ] || { echo "[demo] missing $f.mat"; fail=1; }; done
fi
if [ $fail = 0 ]; then echo "[demo] RESULT: PASS"; else echo "[demo] RESULT: FAIL"; fi
exit $fail
