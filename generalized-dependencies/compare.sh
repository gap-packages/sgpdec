#!/usr/bin/env bash
set -euo pipefail
# Usage: GAPCMD=/path/to/gap ./compare.sh /path/to/advanced /path/to/generalized [extra_cases.g]
# Both package directories must be independently installed/loadable by GAP.
if [[ $# -lt 2 || $# -gt 3 ]]; then echo 'Usage: compare.sh ADVANCED_SGPDEC NEW_SGPDEC [EXTRA_CASES.g]' >&2; exit 2; fi
root=$(cd "$(dirname "$0")" && pwd)
old=$(cd "$1" && pwd); new=$(cd "$2" && pwd)
extra=${3:-}; if [[ -n $extra ]]; then extra=$(cd "$(dirname "$extra")" && pwd)/$(basename "$extra"); fi
cd "$root"
mkdir -p comparison
for mode in reference generalized; do
  pkg=$old; [[ $mode == generalized ]] && pkg=$new
  # JSON string escapes are accepted by GAP for ordinary filesystem paths.
  python3 - "$pkg" "$extra" "$mode" <<'PY'
import json,sys
p,e,m=sys.argv[1:]
with open('comparison/'+m+'.g','w') as f:
 f.write('SetPackagePath("sgpdec", '+json.dumps(p)+');;\n')
 f.write('if LoadPackage("sgpdec")<>true then Error("SgpDec failed to load"); fi;\n')
 f.write('Print("GAP ",GAPInfo.Version,"; SgpDec path ",PackageInfo("sgpdec")[1].InstallationPath,"\\n");;\n')
 if e: f.write('Read('+json.dumps(e)+');;\n')
 f.write('SizeScreen([4096,100000]);;\nRead("tests/compare.g");;\nQUIT_GAP(0);\n')
PY
  { git -C "$pkg" rev-parse HEAD || true; git -C "$pkg" status --porcelain || true; } > "comparison/$mode.provenance.txt" 2>&1
  "${GAPCMD:-gap}" -q -b -r --quitonbreak "comparison/$mode.g" > "comparison/$mode.log" 2>&1
  grep -q '^COMPARISON COMPLETE' "comparison/$mode.log"
  { echo 'case,mode,lower,complexity_upper,chain_upper,complexity_exact,chain_exact,edge_requests,cpu_ms,translator_computations,normal_closures,states,group_cache_hits,orbit_cache_hits,point_orbit_rejects,symmetry_skips,dominated,bound_prunes,stop_reason'; sed -n 's/^GDCSV,//p' "comparison/$mode.log"; } > "comparison/$mode.csv"
done
python3 - <<'PY'
import csv
from pathlib import Path
p=Path('comparison'); a=list(csv.DictReader((p/'reference.csv').open())); b=list(csv.DictReader((p/'generalized.csv').open())); d={(x['case'],x['mode']):x for x in b}
for row in a:
 k=(row['case'],row['mode']); assert k in d, k
 assert row['lower']==d[k]['lower'],('legacy bound changed',k,row,d[k])
for row in b:
 if row['mode'] in ('general-essential','general-critical'):
  k=(row['case'],row['mode']+'-skeleton'); assert row['lower']==d[k]['lower'],('backend mismatch',k)
  k=(row['case'],row['mode'].replace('general-','new-restricted-')); assert int(row['lower'])>=int(d[k]['lower']),('general below restricted',k)
print('Comparison checks passed. CSV and logs in comparison/.')
PY
