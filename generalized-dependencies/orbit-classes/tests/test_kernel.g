# In a fresh GAP session with the modified package installed:
# Read("tests/test_kernel.g");
if LoadPackage("sgpdec")<>true then Error("LoadPackage(sgpdec) failed"); fi;
Read("tests/examples.g");
SetInfoLevel(InfoEssentialDependency,0);
SetAssertionLevel(1);
GDCheck := function(condition,message)
  if not condition then Error(message); fi;
end;

# Independent finite permutation-group enumeration; only for small groups.
GDAllSubgroups := function(M)
  local groups,head,H,g,K,elts;
  groups := [Group(())]; head := 1; elts := Elements(M);
  while head<=Length(groups) do
    H := groups[head]; head := head+1;
    for g in elts do
      if not g in H then
        K := ClosureGroup(H,g);
        if not K in groups then Add(groups,K); fi;
      fi;
    od;
  od;
  return groups;
end;

# Independent translator reference: enumerate the translator semigroup,
# then read all rank-preserving return actions, without a skeleton.
GDBruteP := function(sk,U,G,V)
  local orb,ts,pts,n,w,p,perms,i;
  orb := Set(Enumerate(Orb(G,V,OnFiniteSet)));
  ts := Concatenation(List(orb,Y->IdempotentsForSubset(sk,Y)));
  # Check the removed filter is actually redundant on the tested examples.
  GDCheck(ForAll(ts,f->OnFiniteSet(U,f)=OnFiniteSet(BaseSet(sk),f)),"redundant filter failed");
  if IsEmpty(ts) then return Group(()); fi;
  n := DegreeOfSkeleton(sk); pts := ListBlist([1..n],V); perms := [()];
  for w in Elements(Semigroup(ts)) do
    if OnFiniteSet(V,w)=V then
      p := [1..n]; for i in pts do p[i]:=i^w; od;
      Add(perms,PermList(p));
    fi;
  od;
  return Group(perms);
end;

GDVerifyWitness := function(sk,r,critical)
  local i,U,V,G,H,P,C;
  GDCheck(r.lower=Length(r.path) and r.lower=Length(r.witnessGroups) and
          r.lower=Length(r.identities),"witness lengths differ");
  GDCheck(r.lower<=r.chainUpper and r.chainUpper<=r.upper,"invalid chain interval");
  GDCheck(r.exact=(r.lower=r.upper) and r.chainExact=(r.lower=r.chainUpper),"exact flags differ");
  C := DependencySearchContext(sk);
  for i in [1..r.lower] do
    U := r.path[i]; G := r.witnessGroups[i];
    GDCheck(not IsTrivial(G) and IsSubgroup(C.FullGroup(C.index[U]),G),"invalid witness group");
    GDCheck(r.identities[i]^2=r.identities[i] and
      OnFiniteSet(BaseSet(sk),r.identities[i])=U,"invalid identity");
    if i<r.lower then
      V := r.path[i+1]; H := r.witnessGroups[i+1];
      GDCheck(IsProperFiniteSubset(U,V),"nondecreasing image");
      GDCheck(r.identities[i]*r.identities[i+1]=r.identities[i+1] and
        r.identities[i+1]*r.identities[i]=r.identities[i+1],"identity order");
      P := GDBruteP(sk,U,G,V);
      if critical then
        GDCheck(NormalClosure(H,Intersection(H,P))=H,"invalid critical witness");
      else GDCheck(IsSubgroup(P,H),"invalid essential witness"); fi;
    fi;
  od;
end;

# Exhaustive subgroup chains on small examples, independent of canonical
# selection and search pruning. Deliberately enumerates ALL lower choices.
GDBruteChain := function(sk,critical)
  local C,choices,idx,F,u,best;
  C := DependencySearchContext(sk);
  idx := Filtered([1..Length(C.images)],i->not IsTrivial(C.FullGroup(i)));
  choices := [];
  for u in idx do choices[u] := Filtered(GDAllSubgroups(C.FullGroup(u)),H->not IsTrivial(H)); od;
  F := function(u,G)
    local v,H,P,b;
    b := 1;
    for v in idx do
      if not IsProperFiniteSubset(C.images[u],C.images[v]) then continue; fi;
      P := GDBruteP(sk,C.images[u],G,C.images[v]);
      if IsTrivial(P) then continue; fi;
      for H in choices[v] do
        if (not critical and IsSubgroup(P,H)) or
           (critical and NormalClosure(H,Intersection(H,P))=H) then
          b := Maximum(b,1+F(v,H));
        fi;
      od;
    od;
    return b;
  end;
  best := 0;
  for u in idx do
    # The starting group can be full by upper-group monotonicity.
    best := Maximum(best,F(u,C.FullGroup(u)));
  od;
  return best;
end;

# Iterated normal closure, not merely one closure.
(function()
  local GDM, GDP, GDQ;
  GDM := SymmetricGroup(4); GDP := Group((1,2)(3,4));
  GDCheck(Size(NormalClosure(GDM,GDP))=4,"first closure must be V4");
  GDCheck(GreatestCriticalLowerGroup(GDM,GDP)=GDP,"iterated closure must be C2");
  for GDP in GDAllSubgroups(GDM) do
    GDQ := GreatestCriticalLowerGroup(GDM,GDP);
    GDCheck(NormalClosure(GDQ,Intersection(GDP,GDQ))=GDQ,"Q not admissible");
    GDCheck(ForAll(GDAllSubgroups(GDM),H->
      NormalClosure(H,Intersection(GDP,H))<>H or IsSubgroup(GDQ,H)),"Q not greatest");
  od;
end)();
GDCheck(GreatestCriticalLowerGroup(AlternatingGroup(5),Group((1,2,3)))=AlternatingGroup(5),"simple group shortcut");

# Compare graph, skeleton, and independent brute translator groups on all
# candidate pairs and all upper subgroups (small 26-element example and T3).
(function()
  local GDS, GDSk, GDC, GDC2, GDC3, GDU, GDV, GDG, GDP,
        GDActualKernels, GDKernelSCC, GDImplicitKernels, GDE, GDE2, GDE3;
  for GDS in [FullTransformationSemigroup(3),GDExample26(false),GDProduct(3,2,false)] do
    GDSk := Skeleton(GDS); GDC := DependencySearchContext(GDSk);
    GDC2 := DependencySearchContext(GDSk,rec(translatorBackend:="skeleton"));
    GDC3 := DependencySearchContext(GDSk,rec(translatorBackend:="kernel"));
    GDCheck(Set(GDC.images)=Set(GDC3.images),"kernel inventory differs");
    for GDU in GDC.images do
      GDCheck(GDC.FullGroup(GDC.index[GDU])=GDC3.FullGroup(GDC3.index[GDU]),"full group differs");
      if GDC3.inventoryBackend="regular-kernel" then
        GDActualKernels := Set(List(GDC.idems[GDC.index[GDU]],GDC3.rhofunc));
        GDKernelSCC := GDC3.kernelSCCs[GDC3.imageKernelSCC[GDC3.index[GDU]]];
        GDImplicitKernels := Set(List(Filtered(GDKernelSCC,k->
          IdempotentTester(GDS)(GDC3.points[GDC3.index[GDU]],GDC3.kernelOrbit[k])),
          k->GDC3.kernelOrbit[k]));
        GDCheck(GDActualKernels=GDImplicitKernels,"implicit kernel set differs from actual idempotents");
      fi;
    od;
    for GDU in GDC.images do
      for GDV in GDC.images do
        if IsProperFiniteSubset(GDU,GDV) then
          GDE := DependencyGroupMap(GDC,GDU,GDV);
          GDE2 := DependencyGroupMap(GDC2,GDU,GDV);
          GDE3 := DependencyGroupMap(GDC3,GDU,GDV);
          for GDG in GDAllSubgroups(GDC.FullGroup(GDC.index[GDU])) do
            GDP := GDBruteP(GDSk,GDU,GDG,GDV);
            GDCheck(GDE.Translator(GDG)=GDP,"graph translator differs from brute");
            GDCheck(GDE2.Translator(GDG)=GDP,"skeleton translator differs from brute");
            GDCheck(GDE3.Translator(GDG)=GDP,"kernel translator differs from brute");
            GDCheck(GDE3.Critical(GDG)=GDE.Critical(GDG),"kernel critical transfer differs");
            GDCheck(GDE.Essential(GDG)=GDP,"essential transfer differs");
            GDCheck(GDE.Critical(GDG)=GreatestCriticalLowerGroup(GDC.FullGroup(GDC.index[GDV]),GDP),"critical transfer differs");
          od;
        fi;
      od;
    od;
  od;
end)();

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
        rec(translatorBackend:="skeleton",restrictedBudget:=0),
        rec(translatorBackend:="kernel"),
        rec(translatorBackend:="kernel",smallSubsetChildren:=false,useRankUpper:=false),
        rec(translatorBackend:="kernel",restrictedBudget:=0,optimisticGraph:=false,orbitRepresentatives:=false,prune:=false,fullGroupShortcut:=false)] do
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
# A nonregular semigroup with a nontrivial group and a transient collapse.
# The fallback must remain exact; compare all candidate transfers.
GDS := Semigroup([Transformation([2,1,3,4,5]),Transformation([1,2,4,5,5])]);
GDCheck(not IsRegularSemigroup(GDS),"nonregular fixture not nonregular");
GDSk := Skeleton(GDS); GDC := DependencySearchContext(GDSk,rec(translatorBackend:="graph"));
GDC3 := DependencySearchContext(GDSk,rec(translatorBackend:="kernel"));
GDCheck(GDC3.inventoryBackend="explicit","nonregular inventory did not fall back");
GDCheck(Set(GDC.images)=Set(GDC3.images),"nonregular inventory differs");
for GDU in GDC.images do
  for GDV in GDC.images do
    if IsProperFiniteSubset(GDU,GDV) then
      for GDG in GDAllSubgroups(GDC.FullGroup(GDC.index[GDU])) do
        GDCheck(DependencyGroupMap(GDC,GDU,GDV).Translator(GDG)=
          DependencyGroupMap(GDC3,GDU,GDV).Translator(GDG),"nonregular transfer differs");
      od;
    fi;
  od;
od;
# Labelled forest: loops formed in two different components are transported
# when the components merge; labels need not commute.
GDForest := SGPDEC_GD_LabelledForest(4);
GDForest.Join(1,2,(1,2,3)); GDForest.Join(1,2,(1,3));
GDForest.Join(3,4,(1,2)); GDForest.Join(3,4,(2,3));
GDForest.Join(2,3,(1,3,2));
GDCheck(GDForest.GroupAt(1)=SymmetricGroup(3),"labelled forest merge mismatch");
Print("KERNEL REGRESSIONS PASSED\n");
