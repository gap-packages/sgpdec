# Run from generalized-dependencies in a fresh GAP session.
# Read("tests/test_generalized.g");
if LoadPackage("sgpdec")<>true then Error("LoadPackage(sgpdec) failed"); fi;
Read("tests/examples.g");
SetInfoLevel(InfoEssentialDependency,0);
Read("tests/reference.g");

# Iterated normal closure, not merely one closure.
GDM := SymmetricGroup(4); GDP := Group((1,2)(3,4));
GDCheck(Size(NormalClosure(GDM,GDP))=4,"first closure must be V4");
GDCheck(GreatestCriticalLowerGroup(GDM,GDP)=GDP,"iterated closure must be C2");
for GDP in GDAllSubgroups(GDM) do
  GDQ := GreatestCriticalLowerGroup(GDM,GDP);
  GDCheck(NormalClosure(GDQ,Intersection(GDP,GDQ))=GDQ,"Q not admissible");
 for GDH in GDAllSubgroups(GDM) do
  GDCheck(
    NormalClosure(GDH,Intersection(GDP,GDH))<>GDH
    or IsSubgroup(GDQ,GDH),
    "Q not greatest");
  od;
od;
GDCheck(GreatestCriticalLowerGroup(AlternatingGroup(5),Group((1,2,3)))=AlternatingGroup(5),"simple group shortcut");

# Compare graph, skeleton, and independent brute translator groups on all
# candidate pairs and all upper subgroups (small 26-element example and T3).
for GDS in [FullTransformationSemigroup(3),GDExample26(false),GDProduct(3,2,false)] do
  GDSk := Skeleton(GDS); GDC := DependencySearchContext(GDSk);
  GDC2 := DependencySearchContext(GDSk,rec(translatorBackend:="skeleton"));
  for GDU in GDC.images do
    for GDV in GDC.images do
      if IsProperFiniteSubset(GDU,GDV) then
        GDE := DependencyGroupMap(GDC,GDU,GDV);
        GDE2 := DependencyGroupMap(GDC2,GDU,GDV);
        for GDG in GDAllSubgroups(GDC.FullGroup(GDC.index[GDU])) do
          GDP := GDBruteP(GDSk,GDU,GDG,GDV);
          GDCheck(GDE.Translator(GDG)=GDP,"graph translator differs from brute");
          GDCheck(GDE2.Translator(GDG)=GDP,"skeleton translator differs from brute");
          GDCheck(GDE.Essential(GDG)=GDP,"essential transfer differs");
          GDCheck(GDE.Critical(GDG)=GreatestCriticalLowerGroup(GDC.FullGroup(GDC.index[GDV]),GDP),"critical transfer differs");
        od;
      fi;
    od;
  od;
od;

GDcases := [
  rec(name:="aperiodic",S:=Semigroup([Transformation([1,1,1])]),e:=0,c:=0,brute:=true),
  rec(name:="C2",S:=Semigroup([Transformation([2,1])]),e:=1,c:=1,brute:=true),
  rec(name:="T3",S:=FullTransformationSemigroup(3),e:=2,c:=2,brute:=true),
  rec(name:="26-original",S:=GDExample26(false),e:=2,c:=2,brute:=true),
  rec(name:="26-relabelled",S:=GDExample26(true),e:=2,c:=2,brute:=true),
  rec(name:="T3xC2",S:=GDProduct(3,2,false),e:=2,c:=2,brute:=true),
  rec(name:="T3xT3",S:=GDProduct(3,3,true),e:=2,c:=2,brute:=false),
  rec(name:="B4",S:=GDBurningTower(4),e:=2,c:=3,brute:=true) ];
for GDcase in GDcases do
  Print("TEST ",GDcase.name,"\n"); GDSk:=Skeleton(GDcase.S);
  for GDcritical in [false,true] do
    if GDcritical then GDF:=MaxChainCriticalDependenciesGeneralWithProgress; GDexpected:=GDcase.c;
    else GDF:=MaxChainOfEssentialDependencyGeneralWithProgress; GDexpected:=GDcase.e; fi;
    for GDopts in [rec(),rec(restrictedBudget:=0,optimisticGraph:=false,orbitRepresentatives:=false,prune:=false,fullGroupShortcut:=false),
        rec(restrictedBudget:=0,optimisticJoin:=true,refineOptimisticGraph:=true),
        rec(translatorBackend:="skeleton",restrictedBudget:=0)] do
      GDr:=GDF(GDSk,GDopts);
      GDCheck(GDr.lower=GDexpected and GDr.chainExact,"incorrect maximum chain");
      GDVerifyWitness(GDSk,GDr,GDcritical);
    od;
    if GDcase.brute then
      GDCheck(GDBruteChain(GDSk,GDcritical)=GDexpected,"exhaustive subgroup chain differs");
    fi;
  od;
od;

# Terminal P shortcut and separate chain/complexity ceilings.
GDSk := Skeleton(GDBurningTower(4));
GDr := MaxChainOfEssentialDependencyGeneralWithProgress(GDSk,rec(certifiedChainUpper:=2));
GDCheck(GDr.lower=2 and GDr.chainExact and not GDr.exact and GDr.upper=3,"chain ceiling confused with complexity");
GDr := MaxChainCriticalDependenciesGeneralWithProgress(GDSk,rec(targetLower:=2,restrictedBudget:=0));
GDCheck(GDr.lower=2 and GDr.targetReached and not GDr.chainExact and not GDr.exact,"target confused with maximum");
GDVerifyWitness(GDSk,GDr,true);
GDr := MaxChainCriticalDependenciesGeneralWithProgress(GDSk,rec(maxTests:=0));
GDCheck(GDr.lower=1 and not GDr.chainExact and GDr.stopReason="test-budget","budget stop invalid");
GDVerifyWitness(GDSk,GDr,true);
# Full-group restricted comparison (the legacy 26-example test uses relabel).
GDSk := Skeleton(GDExample26(true));
GDCheck(MaxChainOfEssentialDependency(GDSk)=1,"legacy essential changed");
GDCheck(MaxChainCriticalDependencies(GDSk)=2,"legacy critical changed");
GDCheck(MaxChainOfEssentialDependencyGeneralWithProgress(GDSk,rec(restrictedOnly:=true)).lower=1,"restricted reference mismatch");
GDSk := Skeleton(GDProduct(3,2,false));
GDCheck(MaxChainCriticalDependenciesGeneralWithProgress(GDSk,rec(restrictedOnly:=true)).lower=1,"restricted critical product mismatch");
Read("tests/test_search_optimizations.g");
Print("GENERALIZED REGRESSIONS PASSED\n");
