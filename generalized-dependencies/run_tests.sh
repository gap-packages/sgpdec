#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then echo 'Usage: run_tests.sh NEW_SGPDEC_DIRECTORY' >&2; exit 2; fi
pkg=$(cd "$1" && pwd); cd "$(dirname "$0")"
python3 - "$pkg" <<'PY'
import json,sys
with open('native_test_runner.g','w') as f:
 f.write('SetPackagePath("sgpdec",'+json.dumps(sys.argv[1])+');;\nSetAssertionLevel(1);;\nRead("tests/test_generalized.g");;\nQUIT_GAP(0);\n')
PY
"${GAPCMD:-gap}" -q -b -r --quitonbreak native_test_runner.g | tee native_test.log
grep -q '^GENERALIZED REGRESSIONS PASSED' native_test.log
