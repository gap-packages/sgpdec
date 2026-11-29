# Read after tests/test_kernel.g, which defines independent reference helpers.
# All comparisons use actual ambient-label permutation groups, not orders.
(function()
  local S,sk,ref,C,L,U,V,i,j,all,actual,implicit,ks,ker,g,p,pts,arr,
        fixtures,n,rs,gens,critical,F,R,Q,e,number,groupTests,pairedPositive,pairedNegative;
  fixtures := [FullTransformationSemigroup(3),FullTransformationSemigroup(4),
    GDExample26(false),GDExample26(true),GDProduct(3,2,false),GDBurningTower(4),
    Semigroup([Transformation([1,1,2]),Transformation([1,2,1])]),
    Semigroup([Transformation([1,1,1]),Transformation([1,1,2])]),
    Semigroup([Transformation([2,1,3]),Transformation([1,1,2])]),
    Semigroup([Transformation([2,1,3,4,5]),Transformation([1,2,4,5,5])]),
    Semigroup([Transformation([2,3,4,5,1])]),
    Semigroup([Transformation([2,1,4,3]),Transformation([3,4,1,2])])];
  rs := RandomSource(IsMersenneTwister,20261129);
  for n in [3..5] do
    for i in [1..15] do
      gens := List([1..2],j->Transformation(List([1..n],k->Random(rs,[1..n]))));
      if DegreeOfTransformationSemigroup(Semigroup(gens))>1 then Add(fixtures,Semigroup(gens)); fi;
    od;
  od;
  number := 0; groupTests := 0; pairedPositive := 0; pairedNegative := 0;
  for S in fixtures do
    number := number+1; sk := Skeleton(S);
    # Build the new context before the reference can warm SemigroupData(S).
    C := DependencySearchContext(sk,rec(translatorBackend:="kernel",inventoryBackend:="orbit-classes",groupBackend:="lambda"));
    all := Elements(S);
    ref := DependencySearchContext(sk,rec(translatorBackend:="graph",groupBackend:="schutz"));
    L := DependencySearchContext(sk,rec(translatorBackend:="graph",groupBackend:="lambda"));
    GDCheck(Set(C.images)=Set(ref.images) and Set(L.images)=Set(ref.images),"regular images differ");
    pairedNegative := pairedNegative+C.stats.nonregularImageSCCs;
    pairedPositive := pairedPositive+C.stats.pairedSearches-C.stats.nonregularImageSCCs;
    for U in C.images do
      i := C.index[U]; j := ref.index[U]; pts := C.points[i];
      GDCheck(C.idems[i][1] in all,"constructed idempotent not a semigroup element");
      actual := Set(List(ref.idems[j],C.rhofunc));
      ks := C.kernelSCCs[C.imageKernelSCC[i]];
      implicit := Set(List(Filtered(ks,k->IdempotentTester(S)(pts,C.kernelOrbit[k])),k->C.kernelOrbit[k]));
      GDCheck(actual=implicit,"regular-class kernel inventory differs");
      # Direct full semigroup action on the image, independent of Green methods.
      p := [()];
      for g in all do
        if Set(List(pts,k->k^g))=pts then
          arr := [1..C.n]; for n in pts do arr[n] := n^g; od;
          Add(p,PermList(arr));
        fi;
      od;
      GDCheck(C.FullGroup(i)=Group(p) and C.FullGroup(i)=ref.FullGroup(j)
        and L.FullGroup(L.index[U])=Group(p),"lambda group differs from direct or H-class action");
      groupTests := groupTests+1;
      for V in C.images do
        if IsProperFiniteSubset(U,V) then
          g := C.FullGroup(i);
          GDCheck(DependencyGroupMap(C,U,V).Translator(g)=DependencyGroupMap(ref,U,V).Translator(g),"orbit-class translator differs");
        fi;
      od;
    od;
    for critical in [false,true] do
      if critical then F := MaxChainCriticalDependenciesGeneralWithProgress;
      else F := MaxChainOfEssentialDependencyGeneralWithProgress; fi;
      R := F(sk,rec(translatorBackend:="graph",groupBackend:="schutz",useHolonomy:=false));
      Q := F(sk,rec(translatorBackend:="kernel",inventoryBackend:="orbit-classes",groupBackend:="lambda",useHolonomy:=false));
      GDCheck(R.chainExact and Q.chainExact and R.lower=Q.lower,"orbit-class chain differs");
      GDVerifyWitness(sk,Q,critical);
      GDCheck(ForAll(Q.identities,e->e in all),"witness identity not in S");
    od;
    Print("ORBIT TEST ",number," degree ",C.n," images ",Length(C.images)," paired searches ",C.stats.pairedSearches,"\n");
  od;
  Print("ORBIT GROUP COMPARISONS ",groupTests,"; paired positive ",pairedPositive,"; paired negative ",pairedNegative,"\n");
  GDCheck(pairedNegative>0,"nonregular image exclusion not exercised");
  # Direct positive paired-image test even if the native Schreier root/word
  # order happens to select a regular representative in the positive fixture.
  S := Semigroup([Transformation([1,1,2]),Transformation([1,2,1])]);
  L := Enumerate(LambdaOrb(S),infinity); j := Position(L,[1,2]);
  e := SGPDEC_GD_PairedImageSeed(L,j,OrbSCCLookup(L),OrbitGraph(L),rec(pairedStates:=0));
  GDCheck(e<>fail and e in Elements(S) and Length(Set(List([1..3],k->k^e)))=2 and
    Set(List([1,2],k->k^e))=Set(List([1..3],k->k^e)),"positive paired search failed");
end)();
Print("ORBIT CLASS REGRESSIONS PASSED\n");
