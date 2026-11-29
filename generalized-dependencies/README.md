# SgpDec generalized dependency chains — development overlay

Based on the exact two `lowerbound` files from the supplied
`critical_dependencies_sgpdec.tgz` (the advanced essential/critical progress
implementation). The original files and regression are preserved in `reference/`.
This is a local development patch, not a published SgpDec release.

## Branch and CI

The branch-preparation bundle targets commit `748e3e9179493671a5327e3c8180c578fc819c32` on `feature/essential-dependency-progress`. It preserves the original authors and credits the Waterloo Algebraic Intelligence and Computation Lab for the generalized code. Run `prepare-branch.sh /path/to/sgpdec` from the unpacked bundle, then push the new branch. The script creates a local commit only and refuses a dirty checkout or existing local branch.

After committing, this README and the test runners live in `generalized-dependencies/` in the repository. Execute the runners from that directory or use their full paths. The dedicated GitHub Actions workflow runs the existing package tests, independent finite model, native generalized tests and a pinned-reference comparison on GAP stable-4.14 (native regressions also on master). No CI result is claimed until the workflow actually runs.

## GAP usage

```gap
LoadPackage("sgpdec");;
SetInfoLevel(InfoEssentialDependency,2);;
sk := Skeleton(FullTransformationSemigroup(3));;
E := MaxChainOfEssentialDependencyGeneralWithProgress(sk);;
C := MaxChainCriticalDependenciesGeneralWithProgress(sk);;
Print(E.lower," ",C.lower,"\n");
```

Integer-returning wrappers are `MaxChainOfEssentialDependencyGeneral(sk)` and
`MaxChainCriticalDependenciesGeneral(sk)`. The old APIs remain present and have
unchanged signatures and output conventions. The old essential predicate remains
byte-for-byte unchanged; the redundant `X1*f = X*f` filter is removed from the
old critical predicate. The new restricted modes use the corrected shared
translator implementation, not the old predicates. In particular, the legacy
essential predicate's known trailing-fixed-point issue has not been silently
changed. Use a pinned original checkout for historical results.

### Edges as group-valued maps

```gap
ctx := DependencySearchContext(sk);;
U := FiniteSet([1,2,3],3);; V := FiniteSet([1,2],3);;
G := ctx.FullGroup(ctx.index[U]);;
edge := DependencyGroupMap(ctx,U,V);;
P := edge.Translator(G);;
Qe := edge.Essential(G);;
Qc := edge.Critical(G);;
```

The context owns a lazy edge cache. U and V are SgpDec finite sets (blists),
G is a subgroup of the full permutator group on U, acting on original point
labels. U,V must be nested idempotent images. The edge is a monotone map **on
subgroups**, not a homomorphism between permutation groups. Given G, it computes
P and returns P (essential) or Q_infinity (critical). Equal orbits for fixed U,V
reuse the same translator computation; equal input groups reuse the entire
entry. Trivial output means no nontrivial dependency. Compose maps along a chain
using the delivered group, not the full group at each new image. Convenience
functions `GreatestEssentialDependencyGroup(sk,U,G,V)` and
`GreatestCriticalDependencyGroup(sk,U,G,V)` create a fresh context; reuse a
context for repeated calls.

## Adaptive search and controls

Defaults: rank and support ceilings; bounded restricted image-DAG pass (100
edge requests); simple/prime-order shortcuts; cheap optimistic DAG if needed;
canonical group-aware DFS with containment/depth dominance; orbit symmetry
reduction; rank-preserving labelled graph translator computation. The old
restricted search is not run to exhaustion before fallback unless its restricted
scope is requested or the full-group shortcut proves it is complete. The new
restricted pass computes each image suffix at most once. In critical restricted
mode only one normal closure is needed; its result is cached for fallback.

| Option | Meaning / default |
|---|---|
| `certifiedUpper` | **Proven complexity** upper bound; default degree minus one, optionally holonomy |
| `certifiedChainUpper` | **Proven dependency-chain** ceiling for this mode; default complexity ceiling, further reduced automatically |
| `targetLower` | Stop when a chain of this length is found; no assertion of maximality |
| `restrictedBudget` | Cap restricted pass at this many edge requests (100); `0` skips unless full-group shortcut applies; `infinity` uncapped |
| `restrictedOnly` | Only search maximal-subgroup chains using the new engine (false) |
| `maxTests` | Cap total edge requests (`infinity`); includes cache hits |
| `timeLimitMS` | Cooperative CPU-time limit (`infinity`); checked between operations, not a hard interrupt |
| `useHolonomy` | Reuse cached holonomy by default, true computes it |
| `progressFile`, `heartbeatPairs` | Progress log; heartbeat every 100 requests by default |
| `translatorBackend` | `"graph"` (default), or `"skeleton"` (reference calculation) |
| `optimisticGraph` | Cheap image-only continuation bounds (true) |
| `refineOptimisticGraph` | Also compute full-group translator edges during optimistic phase (false; can cost more) |
| `optimisticJoin` | Optional target-directed group-join relaxation (false; no joined group is used as a witness) |
| `orbitRepresentatives` | One lower image per upper-group orbit (true) |
| `prune` | Dominance and continuation pruning (true); false still uses rigorous global rank/support ceilings and necessary point-orbit rejection |
| `fullGroupShortcut` | Detect all-simple critical/all-prime essential special cases (true) |

For tall burning towers, `rec(certifiedChainUpper:=2)` is a valid essential
ceiling; the automatically computed support bound should also give two. For a
GeniusJumps example where only a conjectural bound n is available, use
`rec(targetLower:=n)` to seek a witness, or `targetLower:=n+1` to seek an
improvement. Do not use a conjectural value as `certifiedUpper` or
`certifiedChainUpper`. A supplied ceiling is trusted, not independently proven.
A budget is cooperative; initial idempotent enumeration, maximal-group
preparation and a single translator computation can themselves be expensive.
Use a process-level timeout for hard wall-clock limits and a progress file to
recover certified lower bounds.

### Result record

The old numerical record fields retain their meanings: `lower`, `upper`,
`exact` (complexity interval collapsed), `path`, `tests`, `successfulEdges`,
`exhausted`, `elapsedMS`. `successfulEdges` counts certified nontrivial edge
requests in actual search phases; optimistic calls do not certify anything.
New fields: `chainUpper`, `chainExact`, `targetReached`, `stopReason`, `scope`
(`general` or `restricted`), `witnessGroups`, `identities`, `restrictedLower`,
`restrictedFinished`, `restrictedAttempted`, and `stats` (translator calculations,
normal closures, cache hits, pruning, phase requests, etc.). An early ceiling
stop can give `chainExact=true` with `exact=false`, and `exhausted=false`.
An exhausted restricted-only result is maximal only in its restricted scope.
Witness groups are permutations on the original labels; `identities` are
actual descending idempotents in S, obtained by sandwiching. To lift a witness
permutation g on Xe to a transformation in its maximal subgroup, use the
transformation x -> (x^e)^g on the original domain.

## Tests and comparisons

Run from the extracted bundle. `GAPCMD` may be set to an absolute path.

```sh
python3 tests/verify_model.py
GAPCMD=/path/to/gap ./run_tests.sh /path/to/new/sgpdec
GAPCMD=/path/to/gap ./compare.sh /path/to/advanced/sgpdec /path/to/new/sgpdec
```

The native regression includes the 26-element example (both labellings), T3,
T3 x C2, T3 x T3, B4, aperiodic and group cases, exhaustive subgroup checks on
small examples, S4 iterated normal closure, A5 simplicity, witness checks,
terminal group handling, target/chain-ceiling separation, zero edge budget,
pruning disabled, optimistic join enabled, and both translator backends.
Comparison runs in separate GAP processes for the old/new installations,
records Git provenance, and writes CSV/logs in `comparison/`. Within a process
semigroup data may be cached; CPU timings are preliminary, not controlled
cold-cache benchmarks. The original and relabelled 26 cases are included;
legacy essential is intentionally skipped on known fragile trailing-fixed-point
cases. The original critical predicate is included on those cases. For larger
experiments run each case/mode in a fresh process with a wall-clock timeout.

For GeniusJumps or your own semigroups, pass a GAP file defining, for example,
`GDExtraCases := [rec(name:="M3",S:=yourM3),rec(name:="S3",S:=yourS3)];;`
after reading the generator/constructor file you actually use. Then pass that
file as the optional third argument to `compare.sh`. The constructor is not
included in the supplied archive, and the bundle does not guess its signature.
The explicit B_n test constructor is intentionally limited to n <= 6; use your
existing efficient generators for large towers. Avoid interpreting these small
regressions as performance measurements on the larger families.

## Verification status

GAP/SgpDec is not installed in the authoring environment. The GAP code and
native tests are therefore a **development candidate, not a tested release**.
Both patches applied cleanly, shell scripts passed `bash -n`, and the separate
Python finite model passed all checks (`model_validation.txt`): 40 semigroups,
500 labelled-graph versus explicit translator-semigroup computations, all 30
subgroups of S4 against all candidate subgroups, exhaustive chain enumeration,
and pruning/optimistic-bound checks. Those tests establish agreement of the
finite mathematical models, not correctness of GAP syntax, integration or speed.
Do not deploy to ongoing experiments before running native regression and
comparison. The local-monoid/J-class quotient optimization remains deferred;
no claim of a polynomial general algorithm is made. The number of incomparable
image/group states can still grow substantially.
