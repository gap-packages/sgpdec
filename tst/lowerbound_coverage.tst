gap> START_TEST("SgpDec package: lowerbound_coverage.tst");
gap> LoadPackage("sgpdec",false);;
gap> SetInfoLevel(InfoEssentialDependency,0);;

# Full transformation semigroups.
gap> cov_sk3 := Skeleton(FullTransformationSemigroup(3));;
gap> cov_sk4 := Skeleton(FullTransformationSemigroup(4));;
gap> cov_U := FiniteSet([1,2,3],3);;
gap> cov_V := FiniteSet([1,2],3);;

# Negative critical-dependency cases.
gap> IsTrivial(CriticalDependencyGroup(cov_sk3,cov_U,cov_U));
true
gap> IsTrivial(CriticalDependencyGroup(cov_sk3,cov_U,FiniteSet([1],3)));
true

# A nontrivial lower group but trivial translator group.
gap> cov_S := Semigroup([Transformation([2,1,3]),Transformation([1,2,1])]);;
gap> cov_sk := Skeleton(cov_S);;
gap> [Size(PermutatorGroup(cov_sk,cov_U)),Size(PermutatorGroup(cov_sk,cov_V))];
[ 2, 2 ]
gap> IsTrivial(CriticalDependencyGroup(cov_sk,cov_U,cov_V));
true

# A translator semigroup with reduced transformation degree.
gap> cov_S := Semigroup([Transformation([1,2,4,3]),Transformation([2,2,3,4])]);;
gap> cov_sk := Skeleton(cov_S);;
gap> cov_U4 := FiniteSet([1,2,3,4],4);;
gap> cov_V4 := FiniteSet([2,3,4],4);;
gap> [Size(PermutatorGroup(cov_sk,cov_U4)),Size(PermutatorGroup(cov_sk,cov_V4))];
[ 2, 2 ]
gap> IsTrivial(CriticalDependencyGroup(cov_sk,cov_U4,cov_V4));
true

# Public greatest-group interfaces.
gap> cov_G := SymmetricGroup(3);;
gap> GreatestEssentialDependencyGroup(cov_sk3,cov_U,cov_G,cov_V)=SymmetricGroup(2);
true
gap> GreatestCriticalDependencyGroup(cov_sk3,cov_U,cov_G,cov_V)=SymmetricGroup(2);
true

# Explicit inventory with kernel-based translators.
gap> cov_C := DependencySearchContext(cov_sk3,rec(translatorBackend:="kernel",inventoryBackend:="explicit"));;
gap> cov_C.inventoryBackend;
"explicit"
gap> DependencyGroupMap(cov_C,cov_U,cov_V).Translator(cov_G)=SymmetricGroup(2);
true
gap> cov_C.stats.kernelCandidates>0;
true

# Progress files and heartbeat reporting.
gap> cov_dir := DirectoryTemporary();;
gap> cov_file := Filename(cov_dir,"progress.txt");;
gap> cov_opts := rec(progressFile:=cov_file,heartbeatPairs:=1,useHolonomy:=false,criticalDependencies:=false);;
gap> cov_r := MaxChainCriticalDependenciesWithProgress(cov_sk4,cov_opts);;
gap> [cov_r.lower,cov_r.upper,cov_r.exact,Length(cov_r.path)];
[ 3, 3, true, 3 ]
gap> cov_opts.criticalDependencies;
false
gap> cov_log := StringFile(cov_file);;
gap> PositionSublist(cov_log,"critical-dependency lower-bound progress")<>fail;
true
gap> PositionSublist(cov_log,"HEARTBEAT")<>fail;
true
gap> PositionSublist(cov_log,"NEW CERTIFIED LOWER BOUND")<>fail;
true
gap> PositionSublist(cov_log,"FINISHED")<>fail;
true

# Generalized search using the holonomy bound and progress file.
gap> cov_r := MaxChainCriticalDependenciesGeneralWithProgress(cov_sk4,rec(useHolonomy:=true,progressFile:=cov_file,heartbeatPairs:=1));;
gap> [cov_r.lower,cov_r.upper,cov_r.exact,cov_r.chainExact];
[ 3, 3, true, true ]
gap> cov_log := StringFile(cov_file);;
gap> PositionSublist(cov_log,"generalized critical-dependency progress")<>fail;
true
gap> PositionSublist(cov_log,"FINISHED")<>fail;
true
gap> PositionSublist(cov_log,"critical-dependency lower-bound progress")=fail;
true
gap> RemoveFile(cov_file);;

# Certified zero bounds on an aperiodic semigroup.
gap> cov_A := Skeleton(Semigroup([Transformation([1,1])]));;
gap> cov_r := MaxChainOfEssentialDependencyWithProgress(cov_A,rec(certifiedUpper:=0));;
gap> [cov_r.lower,cov_r.upper,cov_r.exact,cov_r.tests,cov_r.path];
[ 0, 0, true, 0, [  ] ]
gap> cov_r := MaxChainCriticalDependenciesGeneralWithProgress(cov_A,rec(certifiedUpper:=0));;
gap> [cov_r.lower,cov_r.upper,cov_r.chainExact,cov_r.exact,cov_r.tests];
[ 0, 0, true, true, 0 ]

# Exact chain length need not establish exact complexity.
gap> cov_r := MaxChainCriticalDependenciesGeneralWithProgress(cov_A,rec(useHolonomy:=false,certifiedUpper:=1,certifiedChainUpper:=0));;
gap> [cov_r.lower,cov_r.upper,cov_r.chainExact,cov_r.exact];
[ 0, 1, true, false ]

# Public integer-returning wrappers.
gap> cov_C2 := Skeleton(Semigroup([Transformation([2,1])]));;
gap> MaxChainOfEssentialDependencyGeneral(cov_C2);
Maximum Chain Found:{1,2}
1
gap> MaxChainCriticalDependenciesGeneral(cov_C2);
Maximum Chain Found:{1,2}
1


# Public API argument validation.

gap> MaxChainOfEssentialDependencyWithProgress();
Error, Usage: MaxChainOfEssentialDependencyWithProgress(sk[, rec(...)])
gap> MaxChainOfEssentialDependencyWithProgress(cov_sk3,42);
Error, Second argument must be an options record
gap> MaxChainOfEssentialDependencyWithProgress(cov_sk3,rec(criticalDependencies:=42));
Error, criticalDependencies must be true or false
gap> MaxChainOfEssentialDependencyWithProgress(cov_sk3,rec(heartbeatPairs:=-1));
Error, heartbeatPairs must be a nonnegative integer
gap> MaxChainOfEssentialDependencyWithProgress(cov_sk3,rec(progressFile:=42));
Error, progressFile must be a filename string
gap> MaxChainOfEssentialDependencyWithProgress(cov_sk3,rec(useHolonomy:=42));
Error, useHolonomy must be true or false
gap> MaxChainOfEssentialDependencyWithProgress(cov_sk3,rec(certifiedUpper:=3));
Error, certifiedUpper must be a proven integer in [0,n-1]

gap> MaxChainCriticalDependenciesWithProgress();
Error, Usage: MaxChainCriticalDependenciesWithProgress(sk[, rec(...)])
gap> MaxChainCriticalDependenciesWithProgress(cov_sk3,42);
Error, Second argument must be an options record

gap> DependencySearchContext();
Error, Usage: DependencySearchContext(sk[,options])

gap> MaxChainOfEssentialDependencyGeneralWithProgress(cov_sk3,rec(certifiedUpper:=3));
Error, certifiedUpper must be a proven complexity upper bound in [0,n-1]

gap> MaxChainOfEssentialDependencyGeneralWithProgress();
Error, Usage: MaxChainOfEssentialDependencyGeneralWithProgress(sk[,options])
gap> MaxChainCriticalDependenciesGeneralWithProgress();
Error, Usage: MaxChainCriticalDependenciesGeneralWithProgress(sk[,options])

gap> STOP_TEST("SgpDec package: lowerbound_coverage.tst",10000);
