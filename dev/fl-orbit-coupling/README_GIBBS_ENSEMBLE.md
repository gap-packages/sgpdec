# Coupled Gibbs ensemble experiment (local-only update)

This additive update belongs in the existing experimental SgpDec checkout
containing `dev/fl-orbit-coupling/prototype.g` and `cube.g`.
It does not modify package initialization, the release branch, tags,
PackageInfo.g, workflows, or any prior experiment. It does not push anything.

## Install and run on the Mac

Change directory to the root of your existing experimental repository. Verify
the branch before extracting. Do not run on master or your release worktree.

    git branch --show-current
    git status --short
    test -f dev/fl-orbit-coupling/prototype.g
    test -f dev/fl-orbit-coupling/cube.g
    /usr/bin/unzip -n "$HOME/Downloads/sgpdec-fl-gibbs-ensemble-update.zip"
    "$HOME/gap-4.16.1/gap" -q -b -A -r --quitonbreak dev/fl-orbit-coupling/test_gibbs_ensemble.g
    git status --short

The archive adds only new files. The -n option never overwrites existing files.
If the branch is not the intended experimental branch, stop before extraction.
If either prior experiment file is missing, install the earlier starter and cube
experiment archives first, or locate the correct checkout. The expected earlier
files used for testing are:

    6b87d5c0e79c1f3e97c477df3e31586a1096cb096238eaac64f688a2165e3bb0  prototype.g
    b79149aa0d3d9a29af7cfa48cbfbed91ee29aad87bf7d96e2e7ed99f95177fcb  cube.g

Local modifications are not overwritten, but changed sticker conventions may
require adaptation. The word-aware transversals update is compatible and not
required by this test. No external GAP packages are required.

Expected final line: `GIBBS ENSEMBLE TESTS PASSED`. A singleton search on the
longest pocket fixture intentionally reaches its visit limit; the block search
must succeed. No FroidurePin report configuration is changed.

## Model and API

Load these three files in order from the repository root:

    Read("dev/fl-orbit-coupling/prototype.g");;
    Read("dev/fl-orbit-coupling/cube.g");;
    Read("dev/fl-orbit-coupling/gibbs_ensemble.g");;
    GE := SgpDecFLGibbs;;
    model := GE.Model("pocket");;  # or "rubik"
    dbs := GE.Build(model);;
    scramble := model.moves[4]*model.moves[1]*model.moves[4]^-1*model.moves[1]^-1;;
    state := GE.State(model,scramble);
    GE.Search(model,dbs,scramble,"single",8,2000000);
    GE.Search(model,dbs,scramble,"blocks",8,2000000);
    GE.Sequential(model,scramble).indices;

The face ordering is U,D,L,R,F,B, inherited from cube.g. The pocket model is
the corner projection of the existing fixed-center cube permutations. Whole-cube
rotations are NOT quotiented out. Face-turn metric: U, U2 and U' each cost 1.

- `Orient`, `Coordinates`, `Compose`, `LocalAction` and `WreathStep`
  explicitly realize the position/orientation wreath coordinates.
- `State` and `Step` implement the equivalent fast diagonal product action
  on sticker labels: 7 corner markers, or 7 corner + 11 edge markers.
- `Sequential` uses point stabilizers and returns permutation macros, not
  physical face-turn words.
- `PDB` builds exact local distances on at most four markers within one orbit;
  `Build` constructs the fixed partitions 3+4 corners, and 4+4+3 edges.
- `Search` solves by a common physical word. It returns solved/depth-limit/
  node-limit, with the visited node count and elapsed CPU time. The singleton
  bound includes the per-orbit sum divided by four and rounded up; blocks adds
  the maximum of the block distances. Every returned word is verified on the
  full permutation, not just on one block.

Independent local calculations are structurally parallelizable, but this
prototype runs in one GAP process and does not implement concurrent scheduling
or weighted block databases. These remain research extensions. The search is
bounded, designed for small controlled scrambles, and not a general efficient
full-cube solver.

## Verified pilot

The included `gibbs_pilot_gap4161.log` records a successful run using GAP 4.16.1
in a clean Linux process, with the earlier implementation files unchanged. The original
sticker-model order, wreath composition, zero-sum orientation, parity coupling,
incompatible target pair, exact pattern sizes, stabilizer base and replayed
physical word tests all passed. Mac timings will vary.

For the common seven-quarter-turn scramble, the pocket projection has a
five-face-turn optimum (1,979 vs 75 visits); the full Rubik cube has a
seven-face-turn optimum (22,465 vs 879 visits). The eight-turn pocket fixture
hits a 2,000,000 visit limit with the singleton heuristic, but the block
heuristic solves it in 91,788 visits. These are deterministic pilot fixtures,
not a representative benchmark. Macro counts and physical word lengths are
different quantities.

Do not commit or push until the local output has been inspected.
