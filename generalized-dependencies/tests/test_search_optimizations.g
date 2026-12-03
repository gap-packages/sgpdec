# Regression tests for generalized dependency search optimizations.
# Read after the independent reference helpers in test_generalized.g.

(function()
  local S, sk, C, U, V, G, M, P, Q, E, entry,
        critical, F, r, reference, opts, dir, file, log,
        cases, testcase, configuration, known,
        totalDominated, totalPruned;

  Print("TEST cached first normal closure\n");

  S := GDProduct(3,2,false);
  sk := Skeleton(S);
  C := DependencySearchContext(sk);

  U := FiniteSet([1,2,3,4,5],5);
  V := FiniteSet([1,2,4,5],5);

  G := C.FullGroup(C.index[U]);
  M := C.FullGroup(C.index[V]);

  GDCheck(Size(G)=12,"unexpected upper group");
  GDCheck(M=Group((1,2),(4,5)),"unexpected lower group");

  E := DependencyGroupMap(C,U,V);
  entry := E.Evaluate(G);

  P := GDBruteP(sk,U,G,V);

  GDCheck(P=Group((1,2)),"unexpected translator group");
  GDCheck(entry.P=P,"translator differs from brute");
  GDCheck(not IsBound(entry.Q),"premature critical closure");

  entry.firstClosure := NormalClosure(M,P);

  GDCheck(entry.firstClosure=P,"unexpected first closure");

  Q := E.CriticalEntry(entry);

  GDCheck(Q=P,"cached first closure gave incorrect Q");
  GDCheck(Q=GreatestCriticalLowerGroup(M,P),
          "cached and uncached closures differ");
  GDCheck(NormalClosure(Q,Intersection(Q,P))=Q,
          "cached closure is not admissible");

  for G in GDAllSubgroups(M) do
    GDCheck(
      NormalClosure(G,Intersection(G,P))<>G
      or IsSubgroup(Q,G),
      "cached closure is not greatest");
  od;

  GDCheck(E.CriticalEntry(entry)=Q,
          "cached critical result changed");

  Print("CACHED FIRST CLOSURE PASSED\n");

  Print("TEST optimistic join empty layer\n");

  S := GDProduct(2,2,false);
  sk := Skeleton(S);

  dir := DirectoryTemporary();
  file := Filename(dir,"optimistic-join.log");

  for critical in [false,true] do
    if critical then
      F := MaxChainCriticalDependenciesGeneralWithProgress;
    else
      F := MaxChainOfEssentialDependencyGeneralWithProgress;
    fi;

    known := GDBruteChain(sk,critical);
    GDCheck(known=1,"unexpected exhaustive chain length");

    opts := rec(
      useHolonomy:=false,
      restrictedBudget:=0,
      fullGroupShortcut:=false,
      optimisticGraph:=false,
      optimisticJoin:=true,
      orbitRepresentatives:=false,
      prune:=true,
      progressFile:=file);

    r := F(sk,opts);

    GDCheck(r.lower=known and r.chainExact,
            "optimistic join changed maximum chain");
    GDCheck(r.chainUpper=1,
            "optimistic join did not tighten ceiling");
    GDCheck(r.stopReason="chain-ceiling",
            "unexpected optimistic termination");
    GDCheck(r.stats.generalizedTests=0,
            "unexpected subsequent generalized search");

    log := StringFile(file);
    GDCheck(
      PositionSublist(log,
        "Optimistic join: no chain of length 2")<>fail,
      "empty optimistic layer not exercised");

    GDVerifyWitness(sk,r,critical);
  od;

  RemoveFile(file);

  Print("OPTIMISTIC EMPTY-LAYER CERTIFICATE PASSED\n");

  cases := [
    rec(name:="26-original",
        S:=GDExample26(false), e:=2, c:=2),
    rec(name:="26-relabelled",
        S:=GDExample26(true), e:=2, c:=2),
    rec(name:="T3xC2",
        S:=GDProduct(3,2,false), e:=2, c:=2),
    rec(name:="T3xT2",
        S:=GDProduct(3,2,true)),
    rec(name:="T3xT3",
        S:=GDProduct(3,3,true), e:=2, c:=2),
    rec(name:="T4xC2",
        S:=GDProduct(4,2,false)),
    rec(name:="B4",
        S:=GDBurningTower(4), e:=2, c:=3)
  ];


  Print("TEST local support-bound pruning\n");

  S := GDProduct(3,2,true);

  S := Semigroup(Concatenation(
    List(GeneratorsOfSemigroup(S),
      t -> Transformation(Concatenation(
        List([1..5],i->i^t),[6,7]))),
    [Transformation([1,2,3,4,5,7,6])]));

  GDCheck(Size(S)=216,
          "unexpected direct-product size");

  sk := Skeleton(S);
  C := DependencySearchContext(sk);

  U := FiniteSet([1..7],7);
  V := FiniteSet([1,2,4,6,7],7);

  G := C.FullGroup(C.index[U]);
  M := C.FullGroup(C.index[V]);

  GDCheck(Size(G)=24,
          "unexpected upper direct-product group");

  GDCheck(M=Group((1,2),(6,7)),
          "unexpected lower direct-product group");

  GDCheck(
    SGPDEC_GD_PartialOrbitSize(
      Orbits(G,[1..7],OnPoints),V)=3,
    "unexpected optimistic support");

  P := GDBruteP(sk,U,G,V);

  GDCheck(P=Group((1,2)),
          "unexpected actual translator group");

  GDCheck(Length(MovedPoints(P))=2,
          "unexpected actual translator support");

  GDCheck(
    DependencyGroupMap(C,U,V).Essential(G)=P,
    "computed and brute translator groups differ");

  F := MaxChainOfEssentialDependencyGeneralWithProgress;

  reference := F(sk,rec(
    useHolonomy:=false,
    restrictedBudget:=0,
    fullGroupShortcut:=false,
    optimisticGraph:=false,
    optimisticJoin:=false,
    orbitRepresentatives:=false,
    prune:=false));

  r := F(sk,rec(
    useHolonomy:=false,
    restrictedBudget:=0,
    fullGroupShortcut:=false,
    optimisticGraph:=false,
    optimisticJoin:=false,
    orbitRepresentatives:=false,
    prune:=true));

  GDCheck(reference.lower=2 and reference.chainExact,
          "incorrect unpruned direct-product result");

  GDCheck(r.lower=2 and r.chainExact,
          "local pruning changed maximum chain");

  GDVerifyWitness(sk,reference,false);
  GDVerifyWitness(sk,r,false);

  Print("LOCAL SUPPORT-BOUND REGRESSION PASSED\n");
  Print("Unpruned tests: ",reference.tests,
        "; pruned tests: ",r.tests,
        "; bound prunes: ",r.stats.boundPrunes,"\n");

  totalDominated := 0;
  totalPruned := 0;

  for testcase in cases do
    sk := Skeleton(testcase.S);

    for critical in [false,true] do
      if critical then
        F := MaxChainCriticalDependenciesGeneralWithProgress;
      else
        F := MaxChainOfEssentialDependencyGeneralWithProgress;
      fi;

      reference := F(sk,rec(
        useHolonomy:=false,
        restrictedBudget:=0,
        fullGroupShortcut:=false,
        optimisticGraph:=false,
        optimisticJoin:=false,
        orbitRepresentatives:=false,
        prune:=false));

      GDCheck(reference.chainExact,
              "reference search not exact");

      GDVerifyWitness(sk,reference,critical);

      if critical and IsBound(testcase.c) then
        GDCheck(reference.lower=testcase.c,
                "unexpected critical chain length");
      elif not critical and IsBound(testcase.e) then
        GDCheck(reference.lower=testcase.e,
                "unexpected essential chain length");
      fi;

      for configuration in [
        rec(
          restrictedBudget:=0,
          optimisticGraph:=false,
          optimisticJoin:=false,
          orbitRepresentatives:=false),
        rec(
          restrictedBudget:=0,
          optimisticGraph:=false,
          optimisticJoin:=false,
          orbitRepresentatives:=true),
        rec(
          restrictedBudget:=0,
          optimisticGraph:=false,
          optimisticJoin:=true,
          orbitRepresentatives:=false),
        rec(
          restrictedBudget:=100,
          optimisticGraph:=false,
          optimisticJoin:=false,
          orbitRepresentatives:=false)
      ] do

        opts := ShallowCopy(configuration);
        opts.useHolonomy := false;
        opts.fullGroupShortcut := false;
        opts.prune := true;

        r := F(sk,opts);

        GDCheck(r.chainExact,
                "optimized search not exact");

        GDCheck(r.lower=reference.lower,
                "optimization changed maximum chain");

        GDCheck(r.chainUpper=reference.lower,
                "optimization produced incorrect ceiling");

        GDVerifyWitness(sk,r,critical);

        totalDominated :=
          totalDominated+r.stats.dominated;
        totalPruned :=
          totalPruned+r.stats.boundPrunes;

        Print("OPTIMIZATION TEST ",testcase.name,
          "; critical=",critical,
          "; join=",opts.optimisticJoin,
          "; symmetry=",opts.orbitRepresentatives,
          "; restricted budget=",opts.restrictedBudget,
          "; chain=",r.lower,
          "; dominated=",r.stats.dominated,
          "; bound prunes=",r.stats.boundPrunes,
          "; tests=",r.tests,
          "\n");
      od;
    od;
  od;

  GDCheck(totalDominated>0,
          "dominance pruning was not exercised");
  GDCheck(totalPruned>0,
          "bound pruning was not exercised");

  Print("TOTAL DOMINATED STATES ",totalDominated,"\n");
  Print("TOTAL BOUND PRUNES ",totalPruned,"\n");

  Print("SEARCH OPTIMIZATION REGRESSIONS PASSED\n");

end)();
