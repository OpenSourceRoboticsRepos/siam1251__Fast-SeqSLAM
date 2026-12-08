#!/bin/bash
# OSRR replication demo: Fast-SeqSLAM vs OpenSeqSLAM on Nordland spring (reference) -> winter (query).
set -u
DATA=${DATA:-/data/nordland}
OUT=${OUT:-/out}
SKIP=${DEMO_SKIP:-10}
DS=${DEMO_DS:-50}
N=${DEMO_N:-100}
SCALING=${DEMO_SCALING-"40 20"}
FAST_ONLY=${DEMO_FAST_ONLY-"5 2"}
NMAX=35700
mkdir -p "$OUT"
if [ ! -d "$DATA/spring" ]; then
    echo "[demo] $DATA/spring not found: downloading Nordland 64x32 (467 MB) ..."
    /opt/fast-seqslam/docker/get_nordland.sh /tmp/nordland >/dev/null || { echo "[demo] RESULT: FAIL (no data)"; exit 1; }
    DATA=/tmp/nordland/64x32-grayscale-1fps
fi
echo "[demo] host load: $(cat /proc/loadavg)  nproc(visible)=$(nproc)"
run() { # method skip ds
    octave-cli --no-gui -q --path /opt/fast-seqslam/docker/octave \
        --eval "run_method('$1','$DATA',$2,$NMAX,$3,$N,'$OUT/$1_skip$2')" 2>&1 \
        | grep -v -E "^ans =|^\s*$" | tee -a "$OUT/log.txt" | grep -E "^\[result\]|error|Error"
}
echo "[demo] === main comparison: every ${SKIP}th frame, ds=$DS, N=$N ==="
run fast $SKIP $DS
run seqslam $SKIP $DS
for s in $SCALING; do
    d=$(( DS * SKIP / s )); [ $d -lt 10 ] && d=10
    echo "[demo] === scaling: every ${s}th frame, ds=$d ==="
    run fast $s $d
    run seqslam $s $d
done
for s in $FAST_ONLY; do
    d=$(( DS * SKIP / s )); [ $d -gt 100 ] && d=100
    echo "[demo] === Fast-SeqSLAM only: every ${s}th frame, ds=$d ==="
    run fast $s $d
done
grep "^\[result\]" "$OUT/log.txt" > "$OUT/results.txt"
python3 - "$OUT/results.txt" "$SKIP" <<'PY' || exit 1
import sys, re
rows = [dict(kv.split('=') for kv in l.split()[1:]) for l in open(sys.argv[1])]
n_main = 35700 // int(sys.argv[2]) + (1 if 35700 % int(sys.argv[2]) else 0)
f = [r for r in rows if r['method']=='fast' and int(r['n'])==n_main]
s = [r for r in rows if r['method']=='seqslam' and int(r['n'])==n_main]
if not f or not s:
    print('[demo] RESULT: FAIL (missing main run)'); sys.exit(1)
f, s = f[-1], s[-1]
dauc = float(f['AUC']) - float(s['AUC'])
speed = float(s['total_s']) / float(f['total_s'])
print(f"[demo] main n={n_main}: Fast-SeqSLAM AUC={f['AUC']} R@P100={f['R@P100']} R@P99={f['R@P99']} time={f['total_s']}s | "
      f"SeqSLAM AUC={s['AUC']} R@P100={s['R@P100']} R@P99={s['R@P99']} time={s['total_s']}s | speed-up x{speed:.2f}")
ok = dauc > -0.05 and speed > 1.0
print('[demo] RESULT: ' + ('PASS' if ok else 'FAIL') + f' (AUC diff {dauc:+.3f}, speed-up x{speed:.2f})')
PY
