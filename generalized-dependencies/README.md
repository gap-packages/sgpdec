# Essential and generalized critical dependency computations

This directory contains additional regression tests and research benchmark
scripts for the dependency lower-bound algorithms in SgpDec. The algorithms
are implemented in `lib/lowerbound.gi`; they are not loaded from this directory.
See the SgpDec manual chapter [Essential and critical dependency lower bounds](../doc/lowerbound.xml)
for the mathematical definitions, public interfaces, options and result records.

## GAP example

```gap
LoadPackage("sgpdec");;
sk := Skeleton(FullTransformationSemigroup(3));;
e := MaxChainOfEssentialDependencyGeneralWithProgress(sk);;
c := MaxChainCriticalDependenciesGeneralWithProgress(sk);;
[e.lower,c.lower];
```

The generalized algorithms search over nested idempotent images and compatible
subgroups. The essential transition retains the translator permutation group;
the critical transition uses iterated normal closure in the lower full
permutator group. A returned witness certifies a lower bound on complexity.
`chainExact` concerns maximum dependency-chain length; `exact` concerns
complexity itself. See the manual for the distinction between these quantities.

## Tests

The ordinary package regression tests are in `tst/` and can be run with
`TestPackage("sgpdec")`. The additional tests compare the optimized algorithms
with independent explicit computations on small examples, including actual
permutation groups and exhaustive subgroup-chain searches. They also exercise
search optimizations, kernel translators and regular image inventories.

The native suites share the small example constructors in `tests/examples.g`
and the explicit translator, subgroup-enumeration and witness-checking
helpers in `tests/reference.g`. The latter use the SgpDec image and group
inventory, but check translator and chain computations by explicit enumeration.

From the repository root, with the desired GAP executable on PATH:

```sh
python3 generalized-dependencies/tests/verify_model.py
bash generalized-dependencies/run_tests.sh "$PWD"
gap -q -b -A -r --quitonbreak generalized-dependencies/orbit-classes/tests/test_genius_jumps_generator.g
```

Set `GAPCMD` to an absolute GAP executable path for `run_tests.sh` if needed.
The additional finite Python models are independent mathematical checks,
not dependencies of the GAP package. The specialized CI workflow runs the
native and model regressions. See [orbit-classes/README.md](orbit-classes/README.md)
for the kernel and orbit-class tests and benchmark instructions.

## Research benchmarks

The Genius Jumps examples are constructed on demand by the general
`GeniusJump(n)` constructor, described in the orbit-class README. Historical
explicit inputs are preserved at tag `v1.3.1`; their checksums are recorded
in `orbit-classes/generator_provenance.txt`. Large examples are optional
research benchmarks, not ordinary package regression tests.

`compare.sh OLD_SGPDEC NEW_SGPDEC [EXTRA_CASES.g]` compares the older
progress-aware implementation with the generalized implementation in separate
GAP processes. The historical reference revision is
`748e3e9179493671a5327e3c8180c578fc819c32`. Both package paths must be loadable
by GAP. The script records CSV results, logs and Git provenance. Its timings
are not controlled cold-cache performance measurements.
