# SgpDec API documentation policy

## Public API

All functionality intended for users must be documented in
the SgpDec manual, in accordance with the GAP package
distribution requirements.

Public operations, functions, attributes, properties and
synonyms should have appropriate manual entries explaining
their arguments, semantics and return values. Examples
should be provided where useful and included in the
automated tests.

Internal implementation details and experimental research
functionality not intended as supported public interfaces
need not have individual manual entries.

## Intentionally undocumented declarations

### Internal caching attributes

- FromRepLookup
- FromRepwLookup
- ToRepLookup
- ToRepwLookup

These attributes implement memoization for skeleton
navigation. Users need not access the tables directly.
The public functions FromRep, FromRepw, ToRep, ToRepw
and ComputeSkeletonNavigationTables are documented.

### Internal implementation and testing

- HolonomyGroup@: package-qualified internal function,
  avoiding a naming conflict with another package.
- IsInjectiveHashMapRelation2: alternative implementation
  used for testing.
- MonomialGenerators: internal helper for
  FullCascadeSemigroup. The generators are available via
  Generators(FullCascadeSemigroup(comps)).

### Experimental research functionality

- PhiForHolonomy: experimental functionality related to
  the Covering Lemma. Not currently a supported public
  interface.

## Documentation review

Before a release, build the manual and inspect the output
of ShowPackageVariables("sgpdec") in a fresh GAP session.

Every undocumented item should be reviewed to establish
that it is internal or experimental, rather than missing
public API documentation.

New intentional exclusions should be recorded here with
their rationale.

The GAP distribution requirements are described at:

https://www.gap-system.org/packages/submit/

## Additional GAP audit classifications

`ShowPackageVariables` also reports methods, implementation globals, and
GAP-generated families and types. These are not all separate public API
functions. The following classification supplements the declaration review.

- All eight family/type objects (`DependencyFunctionFamily`,
  `DependencyFunctionType`, `PermCascadeFamily`, `PermCascadeType`,
  `SkeletonFamily`, `SkeletonType`, `TransCascadeFamily`, `TransCascadeType`)
  are internal representation objects.
- The `SGPDEC_GD_*` functions implement dependency search, inventory,
  translator groups, normal closure and pruning. Their supported interfaces
  and options are described in the lower-bound chapter.
- Methods for the four navigation lookup attributes are internal, as are
  `ComputeFromRep`, `ComputeFromRepw`, `ComputeToRep`, `ComputeToRepw` and
  `ComputeSubductionEquivClassRelation`.
- Attractor-cycle parsing/printing and tests: `ACNParse`, `ACNTreePrint`,
  `ACNTestFullTransformationSemigroup`, `ACNTestRandomTransformation`.
- FL construction helpers: `BottomCosetActionReps`, `CosetRep`,
  `CreateFLCascadeGroup`; tests: `TestFLAction`, `TestFLActionAllCoords`,
  `TestFLCosetAction`.
- Holonomy implementation: `ApproximationStages`, `ConstantMapToATile`,
  `GetSlot`, `HolonomyCore`, `NumOfPointsInSlot`, `PermutationOfTiles`,
  `RecChainsBetween`; tests: `TestHolonomyAction`,
  `TestHolonomyCascadeMultiplication`, `TestHolonomyEmulation`,
  `TestHolonomyRelationalMorphism`.
- State-congruence helpers: `ClassesToBeMerged`, `CompletePartition`,
  `MergeClasses`, `ReverseLookup`.
- Emulation helpers: `LocalTransformation`, `MuCheck`, `MuFunc`,
  `MuInvFunc`, `MuLift`, `PsiCheck`, `PsiFunc`, `PsiInvFunc`, `wyLabel`,
  `wyLabelInv`.
- Surmorphism helpers: `IsPermutation`, `PermutationOrResets`.
- `DetectCascadeType` selects the internal cascade representation for
  the cascade constructor; `List2Label` formats graph visualization labels.
- `BinaryRelationByCoverFuncNC` and `MaximalSubsets` implement
  `InclusionCoverRelation`; `StraightenWord` removes loops in a supplied
  trajectory for the public wrapper `Reduce2StraightWord`. These are
  internal implementation helpers.
- `HolonomyInfoString` is an experimental compact reporting format used in
  experiments; not a stable serialization interface.
- Arithmetic, comparison, indexing and action methods for cascades,
  dependency functions and finite sets extend ordinary GAP operations.
  Their semantics belong in the relevant manual sections, not separate
  entries for each method. Check that those sections cover the supported
  operations before release.

`DisplayStringHolonomyComponents`, `AllHolonomyCoords`,
`SgpDecOptionsRec`, `SgpDecTestInstall2`, the three cascade collection
filters, and the holonomy method of `HomomorphismTransformationSemigroup`
are documented in the additional API chapter.

The FL documentation distinguishes the regular action, coset action and
selected point orbit. Release 1.3.0 corrects `Perm2Reps`, uses the regular
action for `FLCascadeGroup(G)`, and reconstructs the inverse of
`IsomorphismPermGroup` from the action on the labelled coordinate domain.
These are documented API changes with deterministic regression tests.
The test and configuration utilities listed above are public; the other
configuration record fields remain internal.
