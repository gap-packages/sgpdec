# Fresh GAP process per case, backend, mode and repeat.
if LoadPackage("sgpdec")<>true then Error("Cannot load SgpDec"); fi;
(function()
  local n,case,rs,gens,g,t,i,j,sk,S,opts,F,R,mode,b,p,stream;
  n := GDbenchDegree; case := GDbenchCase; b := GDbenchBackend; mode := GDbenchMode;
  SetAssertionLevel(1); SetInfoLevel(InfoEssentialDependency,0);
  if case="cyclic" then
    gens := [Transformation(Concatenation([2..n],[1]))];
  elif case="mixed" then
    gens := [Transformation(Concatenation([2,1],[3..n])),
      Transformation(Concatenation([1,2],List([3..n],i->Minimum(i+1,n))))];
  elif case="blocks" then
    gens := List([[2,1,3],[2,3,1],[1,1,3]],t->Transformation(Concatenation(t,[4..n])));
    Add(gens,Transformation(Concatenation([1,2,3],[5..n],[4])));
  elif case="random-lowrank" then
    rs := RandomSource(IsMersenneTwister,20261129+n);
    gens := [];
    for j in [1..3] do
      p := Set(List([1..4],i->Random(rs,[1..n])));
      t := List([1..n],i->Random(rs,p));
      if j=1 and t[n]=n then t[n] := 1; fi;
      Add(gens,Transformation(t));
    od;
  else Error("unknown benchmark case"); fi;
  S := Semigroup(gens); sk := Skeleton(S);
  opts := rec(useHolonomy:=false,useRankUpper:=true);
  if b="graph-schutz" then opts.translatorBackend:="graph"; opts.groupBackend:="schutz";
  elif b="graph-lambda" then opts.translatorBackend:="graph"; opts.groupBackend:="lambda";
  elif b="kernel-legacy" then opts.translatorBackend:="kernel"; opts.inventoryBackend:="legacy";
  elif b="kernel-orbit" then opts.translatorBackend:="kernel"; opts.inventoryBackend:="orbit-classes";
  else Error("unknown benchmark backend"); fi;
  if mode="critical" then F := MaxChainCriticalDependenciesGeneralWithProgress;
  else F := MaxChainOfEssentialDependencyGeneralWithProgress; fi;
  Print("BENCH ENV GAP ",GAPInfo.Version," Semigroups ",PackageInfo("semigroups")[1].Version,"; options ",opts,"\n");
  t := Runtime(); R := F(sk,opts); t := Runtime()-t;
  stream := OutputTextFile(GDbenchResultFile,false);
  if stream=fail then Error("cannot open benchmark result file"); fi;
  SetPrintFormattingStatus(stream,false);
  PrintTo(stream,n,",",DegreeOfSkeleton(sk),",",case,",",b,",",mode,",",GDbenchRepeat,",",R.lower,",",R.chainUpper,",",R.chainExact,",",R.upper,",",t,",",R.stats.inventoryMS,",",R.stats.groupPreparationMS,",",R.tests,"\n");
  CloseStream(stream);
end)();
Print("SMALL BENCHMARK FINISHED\n");
