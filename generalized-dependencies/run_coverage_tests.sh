#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 4 ]]; then
    echo "Usage: $0 GAP_EXECUTABLE GAP_TEST_ROOT PACKAGE_PATH COVERAGE_DIR" >&2
    exit 2
fi

gap_executable="$1"
gap_test_root="$2"
export SGPDEC_COVERAGE_PACKAGE_PATH="$3"
coverage_dir="$4"

source_dir="$(cd "$(dirname "$0")" && pwd)"

mkdir -p "$coverage_dir"

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

cat > "$tmpdir/generalized.g" <<'GAP'
SetPackagePath("sgpdec",
    GAPInfo.SystemEnvironment.SGPDEC_COVERAGE_PACKAGE_PATH);;
SetAssertionLevel(1);;
Read("tests/test_generalized.g");;
QUIT_GAP(0);
GAP

cat > "$tmpdir/orbit.g" <<'GAP'
SetPackagePath("sgpdec",
    GAPInfo.SystemEnvironment.SGPDEC_COVERAGE_PACKAGE_PATH);;
Read("tests/test_kernel.g");;
Read("tests/test_orbit_classes.g");;
QUIT_GAP(0);
GAP

cd "$source_dir"

"$gap_executable" -q -b -r \
    -l "$gap_test_root;" \
    --quitonbreak -o 8g \
    --cover "$coverage_dir/generalized.coverage" \
    "$tmpdir/generalized.g" 2>&1 \
    | tee "$tmpdir/generalized.log"

grep -q '^GENERALIZED REGRESSIONS PASSED' "$tmpdir/generalized.log"

cd "$source_dir/orbit-classes"

"$gap_executable" -q -b -r \
    -l "$gap_test_root;" \
    --quitonbreak -o 8g \
    --cover "$coverage_dir/orbit-classes.coverage" \
    "$tmpdir/orbit.g" 2>&1 \
    | tee "$tmpdir/orbit.log"

grep -q '^KERNEL REGRESSIONS PASSED' "$tmpdir/orbit.log"
grep -q '^ORBIT CLASS REGRESSIONS PASSED' "$tmpdir/orbit.log"

test -s "$coverage_dir/generalized.coverage"
test -s "$coverage_dir/orbit-classes.coverage"

echo "SPECIALIZED REGRESSIONS AND COVERAGE COLLECTION PASSED"
