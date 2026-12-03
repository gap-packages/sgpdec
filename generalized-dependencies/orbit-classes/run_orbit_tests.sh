#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
GAP=${GAP:-gap}
printf 'Read("tests/test_kernel.g");;\nRead("tests/test_orbit_classes.g");;\nQUIT;\n' | "$GAP" -b -q -o "${GAP_MEMORY:-8g}" 2>&1 | tee native_orbit_regressions.log
for marker in 'KERNEL REGRESSIONS PASSED' 'ORBIT CLASS REGRESSIONS PASSED'; do
  grep -q "^$marker" native_orbit_regressions.log || { echo "Missing $marker" >&2; exit 1; }
done
