#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
caseid=${1:-M4}; backend=${2:-kernel}; policy=${3:-independent}; mode=${4:-critical}
[[ $caseid =~ ^[MS][1-5]$ && $backend =~ ^(kernel|graph|skeleton)$ && $policy =~ ^(independent|theorem|degree)$ && $mode =~ ^(critical|essential)$ ]] || { echo 'Usage: bash run_genius.sh M4 [kernel|graph|skeleton] [independent|theorem|degree] [critical|essential]'; exit 2; }
cd "$here"
GAP=${GAP:-gap}; mkdir -p results
# Unique tag keeps previous runs. Path remains relative to bundle root.
tag="results/$(date -u +%Y%m%dT%H%M%SZ)-$$"
# Optional numeric CPU budget (ms); search budgets are cooperative.
limit=${GJ_TIME_LIMIT_MS:-infinity}; [[ $limit =~ ^([0-9]+|infinity)$ ]] || exit 2
verify=${GJ_VERIFY_WITNESS:-true}; [[ $verify =~ ^(true|false)$ ]] || exit 2
reference=${GJ_COMPARE_REFERENCE:-false}; [[ $reference =~ ^(true|false)$ ]] || exit 2
inventory=${GJ_INVENTORY_BACKEND:-}; if [[ -z $inventory ]]; then
  if [[ $backend == kernel ]]; then inventory=orbit-classes; else inventory=legacy; fi
fi
[[ $inventory =~ ^(legacy|explicit|orbit-classes)$ ]] || exit 2
groups=${GJ_GROUP_BACKEND:-auto}; [[ $groups =~ ^(auto|schutz|lambda)$ ]] || exit 2
printf 'GJCase:="%s";; GJBackend:="%s";; GJUpperPolicy:="%s";; GJMode:="%s";; GJRunTag:="%s";; GJTimeLimitMS:=%s;; GJVerifyWitness:=%s;; GJCompareReference:=%s;; GJInventoryBackend:="%s";; GJGroupBackend:="%s";; Read("run_genius_jumps_kernel.g");; QUIT;\n' "$caseid" "$backend" "$policy" "$mode" "$tag" "$limit" "$verify" "$reference" "$inventory" "$groups" | "$GAP" -b -q -o "${GAP_MEMORY:-40g}" 2>&1 | tee "$tag-$caseid-$backend-$mode-$policy.log"
if ! grep -q '^GENIUS JUMPS CASE FINISHED' "$tag-$caseid-$backend-$mode-$policy.log"; then echo 'Case did not finish; inspect the preserved log and progress file.' >&2; exit 1; fi
