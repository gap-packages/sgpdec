# Orbit-class preparation and compact maximal groups

The orbit-class implementation is available in SgpDec and remains opt-in. It does not change the default graph translator, legacy interfaces, Semigroups or orb. See the GAPDoc chapter *Essential and critical dependency lower bounds* for the complete public API, option defaults, result fields and witness interpretation.

## Selecting the backend

```gap
LoadPackage("sgpdec");;
SetInfoLevel(InfoEssentialDependency, 2);;
sk := Skeleton(FullTransformationSemigroup(3));;
opts := rec(translatorBackend := "kernel",
            inventoryBackend := "orbit-classes",
            groupBackend := "lambda",
            useHolonomy := false);;
r := MaxChainCriticalDependenciesGeneralWithProgress(sk, opts);;
```

Use `MaxChainOfEssentialDependencyGeneralWithProgress` for the essential version. The same backend options may be passed to `DependencySearchContext` for reusable subgroup-specific maps.

- `translatorBackend`: `graph` (default), `skeleton` (explicit translator-semigroup reference), or `kernel` (implicit partition restrictions and labelled forest).
- `inventoryBackend`: `legacy` (default; regular-kernel inventory only when the kernel backend and global regularity allow it, otherwise explicit), `explicit`, or `orbit-classes` (requires kernel). The last is applicable to arbitrary finite transformation semigroups, including nonregular semigroups.
- `groupBackend`: `auto` (lambda for orbit-classes, otherwise schutz), `schutz` (H-class method), or `lambda` (compact image-SCC loop groups, also works with explicit inventory).
- `useRankUpper` defaults to true with kernel translators, false otherwise. It uses the number of distinct group-bearing ranks as a complexity upper bound. `certifiedUpper` requires an independently proved complexity upper bound; `certifiedChainUpper` bounds the chain only; `targetLower` is just a target.

`r.chainExact` certifies maximum chain length in `r.scope`, whereas `r.exact` certifies complexity. Do not interpret an exact chain result as exact complexity unless the complexity bounds coincide. See `r.path`, `r.witnessGroups`, `r.identities` for the actual witness.

## Native and finite-model tests

Work in a clean checkout of the desired revision, not the installation used for archived experiments. The shell runners in this directory historically assume that the intended SgpDec is already the one GAP will load. For a separate checkout, explicitly select the package path before loading it. For example, from `generalized-dependencies/orbit-classes` (change GAP executable as needed):

```bash
pkg=$(cd ../.. && pwd)
~/gap-4.13.1/gap -A -r -q -b --quitonbreak -o 8g <<GAP
SetPackagePath("sgpdec", "$pkg");;
SetAssertionLevel(1);;
Read("tests/test_kernel.g");;
Read("tests/test_orbit_classes.g");;
QUIT_GAP(0);
GAP
```

Both `KERNEL REGRESSIONS PASSED` and `ORBIT CLASS REGRESSIONS PASSED` are required. The native tests compare actual groups, actual idempotent membership, exact kernel inventories, translator groups and essential/critical chain maxima against explicit references. For independent Python finite-model checks:

```bash
python3 tests/test_kernel_model.py
python3 tests/test_orbit_classes_model.py
```

For the optional independent Python Genius Jumps checks (n=1,2), install
NumPy and make GAP available on PATH, or specify its executable explicitly:

```bash
GAPCMD=/path/to/gap python3 tests/test_kernel_model.py --genius
```

GAP supplies only the input transformations from the general constructor.
The Python model independently enumerates the monoids, computes the full
permutator groups and checks the exact critical dependency-chain lengths.
The default Python model tests require neither GAP nor NumPy.

The latter passed 540 finite semigroups and 1,206 group comparisons against enumerated stabilizer actions, with checks of idempotent images and kernels, positive paired searches and nonregular-image exclusions. These are mathematical model checks, not native GAP execution.

## Benchmark drivers and provenance

The scripts `run_small_benchmarks.sh` (degrees 6, 9, 12; second argument repetitions) and `run_genius.sh` are available for fresh experiments. Their GAP executable can be supplied using the `GAP` environment variable; ensure it loads the intended package revision. Do not rerun a completed case merely to resume work on documentation. Preserve the constructor revision, raw logs, CSV results and GAP-readable witnesses. The driver uses distinct timestamped result paths. A timing comparison should control cache state, package revisions and input generators.

`run_genius.sh` accepts positional arguments `CASE [kernel|graph|skeleton] [independent|theorem|degree] [critical|essential]`. The default policy is `independent`; it uses the separately established upper bounds in the driver when available and otherwise the automatic rank upper bound. `GJ_COMPARE_REFERENCE=false` is the default. Do not enable the explicit reference for the large n=4 or n=5 cases. `GJ_VERIFY_WITNESS=true` is the default. The witness check uses a separate context; record any decision to disable it. `GJ_INVENTORY_BACKEND=legacy GJ_GROUP_BACKEND=schutz` reproduces the older preparation policy; `GJ_GROUP_BACKEND=lambda GJ_INVENTORY_BACKEND=legacy` isolates the compact group calculation. `GJ_TIME_LIMIT_MS` sets a cooperative CPU-time budget, not a hard timeout. `GAP_MEMORY` overrides the workspace threshold (40g for the large-case driver, not a physical-memory measurement). Run large cases sequentially.

The implementation used in the completed native experiments is identified by `lib/lowerbound.gi` blob `75da110167104d53de042813c59f7c5563470424`; the archived experimental revision is commit `4f90d90effdc176cb07538482f5f89dc2545bf64`. Commit `4d0e885452165be4dfa36c367e1157c443fb6fe3` is a subsequent CI-only revision with the same implementation blob. These are reproducibility references, not package release versions.

The research handoff records completed native tests on GAP 4.13.1 / Semigroups 5.3.7 / orb 4.9.0, including S3, M4, S5 and M5, with witness checks. For S5 the recorded independent complexity interval is [11,11]; for M5 the recorded independent complexity interval is [5,10] with exact critical chain length 5 (`stopReason="exhausted"`). The independently proved construction bound is required to conclude complexity 5 for M5; the exhausted dependency search alone does not prove this upper bound. Large witness checks are not a second explicit enumeration of the entire semigroup. No controlled universal speedup or measured whole-run peak-memory claim is made. Consult the archived native results for timings and provenance. The native results are historical research evidence, not a claim that all supported GAP CI versions have passed.

## Mathematics

### Regular image classes

Let A be the image of a Schreier representative r. If B in A's image SCC is a transversal of ker(r), choose u with Au=B. Then r*u has image B, same kernel as r, and restricts to a permutation of B. An idempotent power certifies regularity. A regular D-class is determined by its image SCC and kernel SCC: each compatible image/kernel pair in these SCCs determines the unique idempotent in the corresponding H-class. This does not require regularity of the whole semigroup.

If no such B works, the selected representative need not be regular even if its image SCC contains an idempotent image. The exact fallback searches reachable pairs (X*w,A*w), starting from the artificial full-set seed and actual image A, with the second coordinate staying in A's SCC. If a diagonal (B,B) is reached by a positive word w, choose a return word v with Bv=A. Then wv has image A, permutes A, and has the same kernel as w, since v is bijective on B. An idempotent power of wv certifies A and the kernel SCC of w. The word w itself need not permute B. Conversely, an idempotent with image A reaches (A,A), so exhaustion without a diagonal excludes the SCC. The fallback may be expensive (product of image-orbit size and SCC size), but neither enumerates S nor relies on a negative representative test alone.

For each certified regular SCC, find its kernel SCC and construct one representative idempotent per nonsingleton image from a compatible kernel. Images of nonregular elements can coincide with regular images; this classifies SCCs containing idempotent images, not every element of S. The artificial seed and singleton images are omitted. Counts of regular/nonregular image SCCs exclude singletons. In particular, zero excluded SCCs does not certify regularity of the whole semigroup.

### Kernel translators

All images in a lower-image orbit under the upper subgroup lie in one regular D-class. It is not sufficient to use only the representative idempotents in the inventory. The entire corresponding kernel SCC describes compatible idempotents implicitly. For each kernel compatible with at least one orbit image, restrict the kernel to the union of those images, canonicalize the partition signature, and deduplicate. A compatible kernel induces a labelled clique of transfers between its transversal images; transfers through any one of them (a bidirectional star) preserve the concrete bijections. A weighted spanning forest streams these star labels, generates loop permutations, and transports loop groups under conjugation when merging components. The result is the exact translator group on the base lower image, not just its order. The algorithm can stop when it equals the full lower group.

### Compact full groups

For any idempotent e with image A, the full permutation action of H_e is the group of closed walks based at A in the original-generator image orbit graph. A word w preserving A gives e*w with image A and kernel ker(e), and (e*w)^k=e when k is the order of its restriction. Conversely each h in H_e preserves A. A path from the SCC root to B induces a bijection p_B. Every internal edge B -> C labelled f gives a root permutation p_B f p_C^-1. An actual return path q_C expresses this permutation as the quotient of closed walks p_B f q_C and p_C q_C; closed paths telescope in the opposite direction. The group at B is obtained by conjugating the root group by p_B and converting to original point labels. One loop group is calculated per SCC; path permutations have degree at most the SCC rank, not the ambient degree. The orbit-class/lambda preparation avoids global IsRegularSemigroup, RhoOrbMults, LambdaOrbMults and the H-class SchutzenbergerGroup method. The full Rho orbit still uses flat kernel lists and may consume substantial memory.

## Uniform Genius Jumps generator

`tests/generators/genius_jumps.g` implements the construction in
Chrystopher L. Nehaniv, *Maximal Subsemigroups of Complexity n in
Transformation Monoids of Complexity 2n+1* (2026),
[arXiv:2612.02521v1](https://arxiv.org/abs/2612.02521v1).

From this directory in a GAP session:

```gap
Read("tests/generators/genius_jumps.g");;
gj := GeniusJump(1);;
S := gj.S;; M := gj.M;;
GJCheckDependencies(gj);
GJCheckEnumeration(gj);
```

For any positive integer `n`, `GeniusJump(n)` returns the two monoids,
their generator lists, degree, middle class data, and witnesses for S_n.
`GeniusJumpData(n)` constructs S_n only; `GJBuildM(data)` adds M_n using
one-sided orbit saturation. `GJCheckDependencies(data)` verifies the
specified witnesses for S_n, not all translator words. Its results are
not an independent complexity computation for M_n. The optional full
enumeration check is recommended only for n=1,2; it checks the complement
identity, not maximality. `GJStrictExample(4)` and `GJStrictExample(5)`
construct small strict critical-dependency examples.

The benchmark driver constructs its input on demand using the uniform
constructor. The six historical explicit fixture files are preserved in
[tag v1.3.1](https://github.com/gap-packages/sgpdec/tree/v1.3.1/generalized-dependencies/orbit-classes/tests).
See `generator_provenance.txt` for their checksums and equivalence checks.
The generated monoids are the same, but the generating sets for M_1 and M_2
may differ; timings must not be treated as controlled comparisons with the
historical inputs. Large n can require considerable time and memory.
For the small regression test, run from the repository root:

```sh
gap -q -b -A -r --quitonbreak generalized-dependencies/orbit-classes/tests/test_genius_jumps_generator.g
```
