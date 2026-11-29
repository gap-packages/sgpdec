# Run via compare.sh or Read after LoadPackage("sgpdec").
# To add GeniusJumps cases, set GDExtraCases to a list of rec(name:=...,S:=...)
# in a custom input file before reading this script. Optional legacy:=false
# skips legacy calls (e.g. a known trailing-fixed-point issue).
Read("tests/examples.g");
SetInfoLevel(InfoEssentialDependency,0);
GDCompareOne := function(name,S,legacy)
  local sk,modes,m,r,start,k,vals;
  sk := Skeleton(S);
  modes := [];
  if legacy=true then
    Add(modes,rec(name:="legacy-essential",F:=MaxChainOfEssentialDependencyWithProgress,opts:=rec()));
  fi;
  if legacy=true or legacy="critical" then
    Add(modes,rec(name:="legacy-critical",F:=MaxChainCriticalDependenciesWithProgress,opts:=rec()));
  fi;
  if IsBound(MaxChainOfEssentialDependencyGeneralWithProgress) then
    Append(modes,[
      rec(name:="new-restricted-essential",F:=MaxChainOfEssentialDependencyGeneralWithProgress,opts:=rec(restrictedOnly:=true)),
      rec(name:="new-restricted-critical",F:=MaxChainCriticalDependenciesGeneralWithProgress,opts:=rec(restrictedOnly:=true)),
      rec(name:="general-essential",F:=MaxChainOfEssentialDependencyGeneralWithProgress,opts:=rec()),
      rec(name:="general-critical",F:=MaxChainCriticalDependenciesGeneralWithProgress,opts:=rec()),
      rec(name:="general-essential-skeleton",F:=MaxChainOfEssentialDependencyGeneralWithProgress,opts:=rec(translatorBackend:="skeleton")),
      rec(name:="general-critical-skeleton",F:=MaxChainCriticalDependenciesGeneralWithProgress,opts:=rec(translatorBackend:="skeleton"))]);
  fi;
  for m in modes do
    # Fresh skeleton per mode, same semigroup; no reuse of skeleton cache.
    # Semigroups itself may cache data on S. Use separate processes for
    # comparisons requiring cold package/semigroup state.
    sk := Skeleton(S); start := Runtime(); r := m.F(sk,m.opts);
    vals := [];
    for k in ["translatorComputations","normalClosures","states","groupCacheHits",
              "orbitCacheHits","pointOrbitRejects","symmetrySkips","dominated","boundPrunes"] do
      if IsBound(r.stats) and IsBound(r.stats.(k)) then Add(vals,String(r.stats.(k)));
      else Add(vals,"NA"); fi;
    od;
    if IsBound(r.chainUpper) then
      Print("GDCSV,",name,",",m.name,",",r.lower,",",r.upper,",",r.chainUpper,",",
        r.exact,",",r.chainExact,",",r.tests,",",Runtime()-start,",",
        JoinStringsWithSeparator(vals,","),",",r.stopReason,"\n");
    else
      Print("GDCSV,",name,",",m.name,",",r.lower,",",r.upper,",NA,",r.exact,
        ",NA,",r.tests,",",Runtime()-start,",",JoinStringsWithSeparator(vals,","),",legacy\n");
    fi;
  od;
end;
GDCompareOne("T3",FullTransformationSemigroup(3),true);
GDCompareOne("26-relabelled",GDExample26(true),true);
GDCompareOne("26-original",GDExample26(false),"critical");
GDCompareOne("T3xC2",GDProduct(3,2,false),"critical");
GDCompareOne("B4",GDBurningTower(4),true);
# B5 and B6 are deliberately opt-in; the explicit constructor is expensive.
if IsBound(GDExtraCases) then
  for GDcase in GDExtraCases do
    if IsBound(GDcase.legacy) then GDCompareOne(GDcase.name,GDcase.S,GDcase.legacy);
    else GDCompareOne(GDcase.name,GDcase.S,true); fi;
  od;
fi;
Print("COMPARISON COMPLETE\n");
