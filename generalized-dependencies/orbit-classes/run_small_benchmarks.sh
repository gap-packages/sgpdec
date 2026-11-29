#!/usr/bin/env bash
# Usage: bash run_small_benchmarks.sh [degree=12] [repetitions=1]
set -euo pipefail
cd "$(dirname "$0")"
degree=${1:-12}; repeats=${2:-1}
[[ $degree =~ ^(6|9|12)$ && $repeats =~ ^[1-9][0-9]*$ ]] || exit 2
GAP=${GAP:-gap}; mkdir -p results
out="results/small-${degree}-$(date -u +%Y%m%dT%H%M%SZ)-$$"; mkdir "$out"
summary="$out/summary.csv"
echo 'requested_degree,degree,case,backend,mode,repeat,lower,chain_upper,chain_exact,complexity_upper,cpu_ms,inventory_ms,group_ms,tests' > "$summary"
for ((r=1;r<=repeats;r++)); do
  for case in cyclic mixed blocks random-lowrank; do
    for mode in essential critical; do
      for b in graph-schutz graph-lambda kernel-legacy kernel-orbit; do
        log="$out/$case-$mode-$b-$r.log"
        printf 'GDbenchDegree:=%s;; GDbenchCase:="%s";; GDbenchBackend:="%s";; GDbenchMode:="%s";; GDbenchRepeat:=%s;; GDbenchResultFile:="%s";; Read("tests/small_benchmark.g");; QUIT;\n' "$degree" "$case" "$b" "$mode" "$r" "${log%.log}.csv" | "$GAP" -b -q -o "${GAP_MEMORY:-8g}" > "$log" 2>&1 || true
        if grep -q '^SMALL BENCHMARK FINISHED' "$log" && [[ -s "${log%.log}.csv" ]]; then
          cat "${log%.log}.csv" | tee -a "$summary"
        else echo "FAILED: $log" >&2; fi
      done
    done
  done
done
python3 tests/summarize_small.py "$summary" "$repeats"
