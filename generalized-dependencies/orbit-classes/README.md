# Orbit-class preparation and compact maximal groups (2026-11-29)

Experimental successor to the native-tested kernel backend. No changes to Semigroups or orb, no new dependencies in GAP. Existing SgpDec defaults and old API entry points remain unchanged. The new benchmark driver explicitly opts into the new algorithm; it does not change the package default. The prior README and previous validation logs describe the predecessor, not native results for this new patch.

## Install and test

Stop or allow the existing M5 process to finish before starting another large run. A running GAP process has already read its source; do not expect this patch to modify it. In the extracted bundle directory:

```
bash apply_orbit_backend.sh ~/gap-4.13.1/pkg/sgpdec
bash run_orbit_tests.sh
bash run_small_benchmarks.sh 12 1
```

The installer verifies the exact old blob (either the installed kernel patch or the original generalized source). It changes only `lib/lowerbound.gi`. It is idempotent. It has been tested against copies of both source versions. Native GAP regressions must print both `KERNEL REGRESSIONS PASSED` and `ORBIT CLASS REGRESSIONS PASSED`. The timing suite runs four backends, four fixture families and two dependency modes, with separate GAP processes, and verifies exact chain agreement. Repeat with 3 or more replicates and degrees 6 and 9 for better timing data. The timing suite needs Python 3 for summary validation; raw CSVs and logs are retained even if the summary fails. Small fixtures are deliberately bounded size, not representative of all degree-12 semigroups. No RAM measurements are automatically collected by this suite.

## Large cases

```
GJ_COMPARE_REFERENCE=false bash run_genius.sh S3
GJ_COMPARE_REFERENCE=false bash run_genius.sh M4
GJ_COMPARE_REFERENCE=false bash run_genius.sh S5
GJ_COMPARE_REFERENCE=false bash run_genius.sh M5
```

Run these sequentially; do not run two large cases in parallel. Defaults: kernel translator, orbit-classes inventory, lambda groups, no holonomy, 40g GAP workspace threshold, independent upper policy, witness verification true. All prior benchmark outputs remain in the previous directory. `GJ_VERIFY_WITNESS=false` can avoid the extra context for a first large run (witness is still saved; explicitly record that verification was disabled). `GJ_INVENTORY_BACKEND=legacy GJ_GROUP_BACKEND=schutz` reproduces the old preparation policy. `GJ_GROUP_BACKEND=lambda GJ_INVENTORY_BACKEND=legacy` isolates the new group algorithm with old regularity/inventory. The old H-class reference can exhaust memory at n=5; do not enable it there. The new backend has not yet run n=5 in native GAP. The full Rho orbit still uses flat kernel lists and may itself be expensive.

## Options

`DependencySearchContext(sk,rec(translatorBackend:="kernel", inventoryBackend:="orbit-classes", groupBackend:="lambda"))`.
The same options pass to `MaxChainCriticalDependenciesGeneralWithProgress` and `MaxChainOfEssentialDependencyGeneralWithProgress`.

- `inventoryBackend`: `legacy` (default, old regularity and explicit fallback), `explicit`, or `orbit-classes` (requires kernel translator). The last is exact for arbitrary finite transformation semigroups, including nonregular ones.
- `groupBackend`: `auto` (lambda for orbit-classes, otherwise schutz), `schutz` (old H-class method), or `lambda` (compact image-SCC loop groups, works even with explicit inventory).
- Existing options and default graph backend remain as before. No automatic threshold is claimed optimal; small benchmarks are intended to guide a later selection policy.

## Mathematics

Let A be the image of a Schreier representative r. If B in A's image SCC is a transversal of ker(r), choose u with Au=B. Then r*u has image B, same kernel as r, and restricts to a permutation of B. An idempotent power gives a genuine idempotent with image B and kernel ker(r). This proves that A's SCC corresponds to a regular D-class. A regular D-class is determined by its image SCC and its kernel SCC: each compatible image/kernel pair in these SCCs defines the unique idempotent in that H-class. This uses standard regular Green-class theory; the entire semigroup need not be regular.

If no B works for that representative, a different element of the same image might still be regular. The exact fallback runs reachability on pairs (X*w,A*w), starting from the artificial full-set seed and the actual vertex A. The second coordinate must stay in A's SCC: any path returning to an idempotent image in that SCC has that property. A diagonal (B,B) is reached iff A's SCC contains an idempotent image. A positive word w has image B and permutes B, so its idempotent power has kernel ker(w). A negative search exhausts all reachable pairs with second coordinate in the SCC and excludes it. The fallback can be expensive (up to the product of the image orbit size and SCC size). It does not enumerate S and does not assume a negative representative test proves nonregularity.

For each certified SCC we identify its kernel SCC, then construct one idempotent per nonsingleton image from a compatible kernel. We first try the last successful kernel; rank is constant in this SCC, so distinct block labels on A suffice for transversality. The test uses only entries at A, avoiding repeated degree-sized scratch arrays. The remaining kernel translator code is unchanged except for accepting the new inventory type. Singleton images cannot carry nontrivial groups and are skipped as before.

For any idempotent e with image A, the full permutation action of H_e equals the group of closed walks based at A in the image orbit graph labelled by original generators. Indeed a word w preserving A gives e*w with image A, kernel ker(e), and (e*w)^k=e for k the order of its restriction; conversely each h in H_e preserves A. An image-SCC path from A to B induces a bijection p_B. Every internal edge B -> C labelled f gives a root permutation p_B f p_C^-1. These generate the closed-walk group: use an actual return path q_C and express the displayed permutation as the quotient of two closed walks p_B f q_C and p_C q_C. Conversely any closed path telescopes. At B the group is the conjugate by p_B, converted to actual point labels. Only one group per SCC is computed; stored path permutations have degree at most the SCC rank, not the ambient degree. No RhoOrbMults, LambdaOrbMults, SchutzenbergerGroup or global IsRegularSemigroup call in the new preparation path.

## Validation status

`python3 tests/test_orbit_classes_model.py` passed 540 finite semigroups (exhaustive pairs of generators on 2 and 3 points, seeded random on 4 and 5 points, and structured examples at 6, 9 and 12), 1,206 group comparisons against enumerated semigroup stabilizer actions, exact idempotent sets and per-image kernels, including 162 detected nonregular semigroups (counted only through degree 4), 25 positive paired searches and 192 excluded nonregular image SCCs. See `validation/orbit_classes_model.txt`. This is independent Python mathematics validation, not execution of the GAP implementation. Native GAP is unavailable in the development container. The new GAP tests compare actual groups, actual idempotent membership, exact kernel inventories, translator groups and essential/critical chain maxima against the old explicit reference. The previous native tests at n<=4 are evidence for the predecessor only. No new GAP benchmark results or speedups are claimed. No repository push was performed.

The S5 predecessor failed at the 40g workspace threshold during RhoOrbMults, after 54,230 image entries, 245,714 kernel entries and 54,000 representative progress; see the user's transcript. Four S5 and two M5 macOS samples are archived in validation/previous_native_profiles. The new method addresses both observed preparation mechanisms; memory at n=5 remains to be measured. The 40g workspace threshold is not measured peak physical memory.
