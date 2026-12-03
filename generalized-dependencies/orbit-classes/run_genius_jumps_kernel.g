# Use a separate GAP process for each case and mode.
# Set GJCase, GJBackend, GJMode, GJUpperPolicy, GJTimeLimitMS before Read if desired.
if LoadPackage("sgpdec")<>true then Error("Cannot load SgpDec"); fi;
if not IsBoundGlobal("SGPDEC_GD_KernelGroup") then Error("Kernel backend is not installed"); fi;
if not IsBound(GJCase) then GJCase:="M4"; fi;
if not IsBound(GJBackend) then GJBackend:="kernel"; fi;
if not IsBound(GJMode) then GJMode:="critical"; fi;
if not IsBound(GJUpperPolicy) then GJUpperPolicy:="independent"; fi;
if not IsBound(GJTimeLimitMS) then GJTimeLimitMS:=infinity; fi;
if not IsBound(GJHeartbeat) then GJHeartbeat:=10; fi;
if not IsBound(GJMaxTests) then GJMaxTests:=infinity; fi;
if not IsBound(GJRunTag) then GJRunTag:="GJ-kernel"; fi;
if not IsBound(GJBundleDir) then GJBundleDir:="."; fi;
if not IsBound(GJGeneratorDir) then GJGeneratorDir:=Concatenation(GJBundleDir,"/tests/generators"); fi;
if not IsBound(GJVerifyWitness) then GJVerifyWitness:=true; fi;
if not IsBound(GJCompareReference) then GJCompareReference:=false; fi;
if not IsBound(GJInventoryBackend) then
  if GJBackend="kernel" then GJInventoryBackend:="orbit-classes";
  else GJInventoryBackend:="legacy"; fi;
fi;
if not IsBound(GJGroupBackend) then GJGroupBackend:="auto"; fi;
if not GJCase in ["M1","S1","M2","S2","M3","S3","M4","S4","M5","S5"] then Error("Invalid GJCase"); fi;
if not GJBackend in ["kernel","graph","skeleton"] then Error("Invalid backend"); fi;
if not GJMode in ["critical","essential"] then Error("Invalid mode"); fi;
SetAssertionLevel(1);; SetInfoLevel(InfoEssentialDependency,2);;
GJn:=Int(GJCase{[2..Length(GJCase)]});;
GJFile:=Concatenation(GJGeneratorDir,"/genius_jump_n",String(GJn),".g");;
if IsExistingFile(GJFile) then Read(GJFile);
elif GJn<=3 then
  GJFile:=Concatenation(GJBundleDir,"/tests/recovered_generators.g"); Read(GJFile);
else Error("Missing generator file: ",GJFile); fi;
GJS:=Semigroup(ValueGlobal(Concatenation(GJCase,"gens")));;
GJSk:=Skeleton(GJS);;
if GJCompareReference and GJn>=4 then Error("Explicit reference comparison is unsafe for n>=4"); fi;
# Independent bounds: prior holonomy for n<=3 and M4 plus the certified
# nonaperiodic J-depth/rank upper bound calculated from the group inventory.
# The degree policy disables the rank-based complexity bound.
GJOpts:=rec(translatorBackend:=GJBackend,inventoryBackend:=GJInventoryBackend,groupBackend:=GJGroupBackend,useHolonomy:=false,useRankUpper:=GJUpperPolicy<>"degree",
  heartbeatPairs:=GJHeartbeat,timeLimitMS:=GJTimeLimitMS,maxTests:=GJMaxTests);;
if GJUpperPolicy="independent" then
  if GJCase[1]='M' and GJn<=4 then GJOpts.certifiedUpper:=2*GJn;
  elif GJCase[1]='S' and GJn<=3 then GJOpts.certifiedUpper:=2*GJn+1; fi;
elif GJUpperPolicy="theorem" then
  # Explicitly a theorem-informed run, NOT an independent complexity check.
  if GJCase[1]='M' then GJOpts.certifiedUpper:=GJn;
  else GJOpts.certifiedUpper:=2*GJn+1; fi;
elif GJUpperPolicy<>"degree" then Error("Invalid upper policy"); fi;
GJBase:=Concatenation(GJRunTag,"-",GJCase,"-",GJBackend,"-",GJMode,"-",GJUpperPolicy);;
GJOpts.progressFile:=Concatenation(GJBase,"-progress.txt");;
Print("CASE ",GJCase,"; backend ",GJBackend,"; mode ",GJMode,"; upper policy ",GJUpperPolicy,"\n");
Print("GAP ",GAPInfo.Version,"; Semigroups ",PackageInfo("semigroups")[1].Version,
  "; orb ",PackageInfo("orb")[1].Version,"; SgpDec ",PackageInfo("sgpdec")[1].Version,"\n");
Print("SgpDec path: ",PackageInfo("sgpdec")[1].InstallationPath,"\n");
Print("Generator file: ",GJFile,"; generators ",Length(GeneratorsOfSemigroup(GJS)),
  "; degree ",DegreeOfSkeleton(GJSk),"; assertion level 1\n");
Print("Options: ",GJOpts,"\n");
if GJMode="critical" then GJR:=MaxChainCriticalDependenciesGeneralWithProgress(GJSk,GJOpts);;
else GJR:=MaxChainOfEssentialDependencyGeneralWithProgress(GJSk,GJOpts);; fi;
# Preserve the actual witness, rather than only its length. GAP-readable.
GJW:=rec(path:=List(GJR.path,U->ListBlist([1..DegreeOfSkeleton(GJSk)],U)),
  groups:=List(GJR.witnessGroups,GeneratorsOfGroup),identities:=GJR.identities);;
GJStream:=OutputTextFile(Concatenation(GJBase,"-witness.g"),false);;
SetPrintFormattingStatus(GJStream,false);; PrintTo(GJStream,"GJW := ",GJW,";;\n"); CloseStream(GJStream);;
Print("Witness ranks: ",List(GJR.path,SizeBlist),"; group orders: ",List(GJR.witnessGroups,Size),"\n");
Print("Result: ",GJR.lower," <= complexity <= ",GJR.upper,
  "; chain upper ",GJR.chainUpper,"; chain exact ",GJR.chainExact,"; exact complexity ",GJR.exact,
  "; CPU ms ",GJR.elapsedMS,"\nStats: ",GJR.stats,"\n");
# Regression expectations are not passed to the search, except explicitly
# when theorem policy was selected. The known exact critical chains n<=3
# are previous GAP results; n=4 also has independent Python confirmation.
# n=5 expectations follow the preprint, not a completed native benchmark.
GJExpected:=fail;;
if GJMode="critical" then
  if GJCase[1]='M' then GJExpected:=GJn; else GJExpected:=2*GJn+1; fi;
fi;
if GJExpected<>fail then
  if GJR.lower>GJExpected or (GJR.chainExact and GJR.lower<>GJExpected) then
    Error("Result contradicts expected critical-chain maximum");
  fi;
  Print("Expected critical maximum: ",GJExpected,"; attained: ",GJR.lower=GJExpected,"\n");
fi;
# Witness validation is untimed and uses a fresh context. For large cases
# default to kernel; set GJVerifyWitness:=false if memory is constrained.
# For controlled cross-backend tests run GJBackend=graph separately.
if GJCompareReference and GJn>=4 then Error("Explicit reference comparison is unsafe for n>=4"); fi;
if GJVerifyWitness or GJCompareReference then
  GJC:=DependencySearchContext(GJSk,rec(translatorBackend:=GJBackend,inventoryBackend:=GJInventoryBackend,groupBackend:=GJGroupBackend));;
  if GJCompareReference then
    GJRef:=DependencySearchContext(GJSk,rec(translatorBackend:="graph"));;
    if Set(GJC.images)<>Set(GJRef.images) then Error("Image inventories differ"); fi;
  fi;
  for GJi in [1..GJR.lower] do
    GJU:=GJR.path[GJi]; GJG:=GJR.witnessGroups[GJi]; GJe:=GJR.identities[GJi];
    if GJe^2<>GJe or OnFiniteSet(BaseSet(GJSk),GJe)<>GJU or IsTrivial(GJG) or
       not IsSubgroup(GJC.FullGroup(GJC.index[GJU]),GJG) then Error("Invalid witness level"); fi;
    if GJi<GJR.lower then
      GJV:=GJR.path[GJi+1]; GJH:=GJR.witnessGroups[GJi+1]; GJf:=GJR.identities[GJi+1];
      if not IsProperFiniteSubset(GJU,GJV) or GJe*GJf<>GJf or GJf*GJe<>GJf then Error("Invalid witness order"); fi;
      GJP:=DependencyGroupMap(GJC,GJU,GJV).Translator(GJG);
      if GJCompareReference and
        GJP<>DependencyGroupMap(GJRef,GJU,GJV).Translator(GJG) then
        Error("Concrete witness translator groups differ across backends");
      fi;
      if GJMode="critical" then
        if NormalClosure(GJH,Intersection(GJH,GJP))<>GJH then Error("Invalid critical witness"); fi;
      elif not IsSubgroup(GJP,GJH) then Error("Invalid essential witness"); fi;
    fi;
  od;
  Print("Witness validation passed (untimed)\n");
  if GJCompareReference then Print("Concrete witness translator groups agree with graph backend\n"); fi;
fi;
GJStream:=OutputTextFile(Concatenation(GJBase,"-summary.csv"),false);;
SetPrintFormattingStatus(GJStream,false);;
PrintTo(GJStream,"case,backend,mode,upper_policy,lower,upper,chain_upper,chain_exact,complexity_exact,stop_reason,cpu_ms,tests,inventory_ms,group_ms,kernel_candidates,kernel_restrictions,kernel_duplicates,star_edges\n",
  GJCase,",",GJBackend,",",GJMode,",",GJUpperPolicy,",",GJR.lower,",",GJR.upper,",",GJR.chainUpper,",",GJR.chainExact,",",GJR.exact,",",GJR.stopReason,",",GJR.elapsedMS,",",GJR.tests,",",GJR.stats.inventoryMS,",",GJR.stats.groupPreparationMS,",",GJR.stats.kernelCandidates,",",GJR.stats.kernelRestrictions,",",GJR.stats.kernelDuplicates,",",GJR.stats.starEdges,"\n");;
CloseStream(GJStream);;
Print("GENIUS JUMPS CASE FINISHED\n");
