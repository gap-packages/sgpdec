#############################################################################
##
## lowerbound.gd           SgpDec package
##
## Copyright (C) 2023
##
## Thomas Gao, Chrystopher L. Nehaniv
## Generalized dependency-chain code: Waterloo Algebraic Intelligence and Computation Lab
##
## AI assistance disclosure:
## Chrystopher L. Nehaniv used generative AI assistance (OpenAI ChatGPT,
## GPT-6.2) in implementing the new lower bound methods of Derets--Nehaniv
## for Krohn--Rhodes complexity, optimizing their computational efficiency,
## and developing associated regression tests and documentation. He takes
## responsibility for these software contributions and their mathematical
## correctness.
##
## Checks essential dependency for Rhodes–Tilson complexity lower bound.
##

InstallGlobalFunction(IdempotentsForSubset,
function(sk, set)
  return Filtered(Idempotents(TransSgp(sk)),
                  e -> OnFiniteSet(BaseSet(sk), e) = set);
end);

# EssentialDependencyGroup
InstallGlobalFunction(EssentialDependencyGroup, function(sk, x1, x2)
  local G1, CalX2, CalI2, skJ, e1, JGroup, S;
  S := TransSgp(sk);

  if IsSubsetBlist(x1, x2) then
    for e1 in IdempotentsForSubset(sk, x1) do
      G1 := SchutzenbergerGroup(HClass(S, e1));

      CalX2 := Enumerate(Orb(G1, x2, OnFiniteSet));

      # Get all idempotents with images that are members of CalX2;
      CalI2 := Concatenation(List(CalX2, Xt -> IdempotentsForSubset(sk, Xt)));

      if IsEmpty(CalI2) then
        continue;
      fi;
      
      skJ := Skeleton(Semigroup(CalI2));

      if x2 in ExtendedImageSet(skJ) then
        JGroup := PermutatorGroup(skJ, x2);

#  Test for Essential Dependency of J. Rhodes: 
        if IsSubgroup(JGroup,PermutatorGroup(sk, x2)) then 
          Assert( 1, PermutatorGroup(sk, x2) = JGroup, 
            Concatenation("PermutatorGroup(sk, x2) <> JGroup\nx2 = ", 
              TrueValuePositionsBlistString(x2), "\nx1 = ",
              TrueValuePositionsBlistString(x1), "\n") );
          return JGroup;
        fi;
      fi;
    od;
  fi;
  return Group(());
end);


# Derets--Nehaniv critical dependency. Return the lower permutator group
# when the translator subgroup normally generates it, or the trivial group.
InstallGlobalFunction(CriticalDependencyGroup, function(sk, x1, x2)
  local G1, G2, CalX2, CalI2, skJ, JGroup, Y, n;

  if not IsProperFiniteSubset(x1, x2)
     or IsEmpty(IdempotentsForSubset(sk, x1))
     or IsEmpty(IdempotentsForSubset(sk, x2)) then
    return Group(());
  fi;

  # On an idempotent image, the permutator group is the faithful image
  # of the maximal subgroup at any idempotent with that image.
  G1 := PermutatorGroup(sk, x1);
  G2 := PermutatorGroup(sk, x2);
  if IsTrivial(G1) or IsTrivial(G2) then
    return Group(());
  fi;

  CalX2 := Enumerate(Orb(G1, x2, OnFiniteSet));
  CalI2 := Concatenation(List(CalX2, Xt -> IdempotentsForSubset(sk, Xt)));
  # Since X*f is contained in x1 and f fixes its image pointwise,
  # x1*f = X*f automatically. No additional filter.
  if IsEmpty(CalI2) then
    return Group(());
  fi;

  skJ := Skeleton(Semigroup(CalI2));
  # GAP can omit trailing points fixed by every translator. Re-encode
  # x2 in the smaller universe, retaining the original point labels.
  # The missing points are fixed by all translator words.
  n := DegreeOfSkeleton(skJ);
  Y := FiniteSet(Filtered(ListBlist([1..Length(x2)], x2), p -> p <= n), n);
  if SizeBlist(Y) <= 1 or not Y in ForwardOrbit(skJ) then
    return Group(());
  fi;
  JGroup := PermutatorGroup(skJ, Y);

  # Critical rather than essential dependency: normal generation.
  if NormalClosure(G2, Intersection(G2, JGroup)) = G2 then
    return G2;
  fi;
  return Group(());
end);


# -----------------------------------------------------------------------------
# Progress-aware essential- and critical-dependency lower bounds.
#
# The algebraic decision procedure EssentialDependencyGroup above is UNCHANGED.
# Each increase in the currently proved chain length is a valid lower bound,
# even when the entire search is not finished.
#
# GAP Info levels:
#   0 : no progress messages (default)
#   1 : each improved lower bound, its witness, and exactness on stopping
#   2 : level 1 plus preparation, periodic heartbeats and final statistics
#
# For a one-argument call MaxChainOfEssentialDependency(sk) still returns an
# integer and prints the historical "Maximum Chain Found:" final line.
# -----------------------------------------------------------------------------

InstallGlobalFunction(MaxChainOfEssentialDependencyWithProgress, function(arg)
  local sk, options, heartbeat, progressFile, upper, started,
        best, bestPath, tested, successful, stopped, completed,
        orbit, covers, closure, chainSizes, maxChild,
        Report, PathFrom, PathText, Improve, DFS, i, result, out,
        useHolonomy, edgeTest, dependencyName;

  if Length(arg) < 1 or Length(arg) > 2 then
    Error("Usage: MaxChainOfEssentialDependencyWithProgress(sk[, rec(...)])");
  fi;
  sk := arg[1];
  options := rec();
  if Length(arg) = 2 then
    options := arg[2];
  fi;
  if not IsRecord(options) then
    Error("Second argument must be an options record");
  fi;
  edgeTest := EssentialDependencyGroup;
  dependencyName := "essential";
  if IsBound(options.criticalDependencies) then
    if not IsBool(options.criticalDependencies) then
      Error("criticalDependencies must be true or false");
    fi;
    if options.criticalDependencies then
      edgeTest := CriticalDependencyGroup;
      dependencyName := "critical";
    fi;
  fi;
  heartbeat := 100;
  if IsBound(options.heartbeatPairs) then
    heartbeat := options.heartbeatPairs;
  fi;
  if not IsInt(heartbeat) or heartbeat < 0 then
    Error("heartbeatPairs must be a nonnegative integer");
  fi;

  progressFile := fail;
  if IsBound(options.progressFile) then
    progressFile := options.progressFile;
    if not IsString(progressFile) then
      Error("progressFile must be a filename string");
    fi;
    out := OutputTextFile(progressFile, false);
    if out = fail then
      Error("Cannot open progressFile for writing");
    fi;
    SetPrintFormattingStatus(out, false);
    PrintTo(out, "# SgpDec ", dependencyName, "-dependency lower-bound progress\n");
    CloseStream(out);
  fi;

  Report := function(level, message)
    local stream;
    Info(InfoEssentialDependency, level, message);
    if progressFile <> fail then
      stream := OutputTextFile(progressFile, true);
      if stream = fail then
        Error("Cannot append to progressFile");
      fi;
      SetPrintFormattingStatus(stream, false);
      PrintTo(stream, message, "\n");
      CloseStream(stream);
    fi;
  end;

  started := Runtime();
  upper := DegreeOfSkeleton(sk) - 1;
  # Avoid an expensive holonomy calculation unless explicitly requested.
  # If already cached on the skeleton, its bound is free to reuse.
  useHolonomy := HasGroupComponents(sk);
  if IsBound(options.useHolonomy) then
    if not IsBool(options.useHolonomy) then
      Error("useHolonomy must be true or false");
    fi;
    useHolonomy := options.useHolonomy;
  fi;
  if useHolonomy then
    upper := Minimum(upper, Length(Filtered(GroupComponents(sk),
      level -> ForAny(level, g -> not IsTrivial(g)))));
  fi;
  if IsBound(options.certifiedUpper) then
    if not IsInt(options.certifiedUpper)
       or options.certifiedUpper < 0
       or options.certifiedUpper > DegreeOfSkeleton(sk)-1 then
      Error("certifiedUpper must be a proven integer in [0,n-1]");
    fi;
    upper := Minimum(upper, options.certifiedUpper);
  fi;

  best := 0;
  bestPath := [];
  tested := 0;
  successful := 0;
  stopped := false;
  completed := false;
  Report(2, Concatenation("Start: degree=", String(DegreeOfSkeleton(sk)),
    ", certified upper=", String(upper)));

  if upper = 0 then
    Report(1, "EXACT: certified upper bound is zero");
    return rec(lower:=0, upper:=0, exact:=true, path:=[],
      tests:=0, successfulEdges:=0, exhausted:=false,
      elapsedMS:=Runtime()-started);
  fi;

  if dependencyName = "critical" then
    Report(2, "Using critical dependencies (normal closure)");
  fi;
  Report(2, "Preparing image orbit and inclusion relations...");
  orbit := ForwardOrbit(sk);
  covers := InclusionCoverRelation(sk);
  closure := TransitiveClosureBinaryRelation(covers);
  chainSizes := ListWithIdenticalEntries(Length(orbit), -1);
  maxChild := ListWithIdenticalEntries(Length(orbit), -1);
  Report(2, Concatenation("Prepared ", String(Length(orbit)),
       " image sets; beginning dependency tests"));

  PathFrom := function(j)
    local p, xs, count;
    p := j;
    xs := [];
    count := 0;
    while p <> -1 do
      Add(xs, orbit[p]);
      p := maxChild[p];
      count := count + 1;
      if count > Length(orbit) then
        Error("Internal error: cycle in dependency chain");
      fi;
    od;
    return xs;
  end;

  PathText := function(xs)
    local s, x;
    s := "";
    for x in xs do
      if Length(s) > 0 then
        s := Concatenation(s, " -> ");
      fi;
      s := Concatenation(s, TrueValuePositionsBlistString(x));
    od;
    return s;
  end;

  Improve := function(j, newLen)
    if newLen > best then
      best := newLen;
      bestPath := PathFrom(j);
      if Length(bestPath) <> best then
        Error("Internal error: witness length inconsistent");
      fi;
      Report(1, Concatenation("NEW CERTIFIED LOWER BOUND ",
        String(best), "/", String(upper), " after ", String(tested),
        " edge tests (", String(Runtime()-started), " ms)"));
      Report(1, Concatenation("Witness: ", PathText(bestPath)));
      if best = upper then
        stopped := true;
        Report(1, "EXACT: lower bound meets certified upper; stopping");
      fi;
    fi;
  end;

  DFS := function(j)
    local X, children, child, desc, Y, d, candidate, k, edgeGroup;
    if stopped then return 0; fi;
    if chainSizes[j] <> -1 then return chainSizes[j]; fi;
    X := orbit[j];
    if IsTrivial(PermutatorGroup(sk, X)) then
      chainSizes[j] := 0;
      return 0;
    fi;

    # Preserve the existing SgpDec ordering: first recurse on covers, then
    # test proper descendants. The transitive closure is computed only once.
    children := Images(covers, X);
    children := Filtered(children, child -> SizeBlist(child) > 1);
    for child in children do
      k := Position(orbit, child);
      if k = fail then
        Error("Inclusion cover contains a non-orbit image");
      fi;
      DFS(k);
      if stopped then return 0; fi;
    od;

    chainSizes[j] := 1;
    Improve(j, 1);
    if stopped then return 1; fi;

    desc := Images(closure, X);
    desc := Filtered(desc, Y -> SizeBlist(Y) > 1
      and SizeBlist(Y) < SizeBlist(X));
    for Y in desc do
      d := Position(orbit, Y);
      if d = fail then
        Error("Inclusion closure contains a non-orbit image");
      fi;
      if chainSizes[d] = -1 then DFS(d); fi;
      if stopped then return 0; fi;
      if chainSizes[d] = 0 then continue; fi;
      # A successful edge to a shorter path cannot improve this vertex.
      if chainSizes[d] + 1 <= chainSizes[j] then continue; fi;

      edgeGroup := edgeTest(sk, X, Y);
      tested := tested + 1;
      if not IsTrivial(edgeGroup) then
        successful := successful + 1;
        candidate := chainSizes[d] + 1;
        if candidate > chainSizes[j] then
          chainSizes[j] := candidate;
          maxChild[j] := d;
          Improve(j, candidate);
          if stopped then return chainSizes[j]; fi;
        fi;
      fi;
      if heartbeat > 0 and tested mod heartbeat = 0 then
        Report(2, Concatenation("HEARTBEAT ", String(tested),
          " completed edge tests; best lower=", String(best),
          "/", String(upper), "; elapsed=",
          String(Runtime()-started), " ms"));
      fi;
    od;
    return chainSizes[j];
  end;

  for i in [1..Length(orbit)] do
    if stopped then break; fi;
    DFS(i);
  od;
  completed := not stopped;
  if completed then
    Report(2, Concatenation("EXHAUSTED SEARCH: maximum verified chain length=",
      String(best), "; certified upper=", String(upper)));
  fi;
  result := rec(lower:=best, upper:=upper, exact:=(best=upper),
    path:=bestPath, tests:=tested, successfulEdges:=successful,
    exhausted:=completed, elapsedMS:=Runtime()-started);
  Report(2, Concatenation("FINISHED: ", String(best), " <= c(S) <= ",
    String(upper), "; exact=", String(result.exact),
    "; tests=", String(tested), "; elapsed=",
    String(result.elapsedMS), " ms"));
  return result;
end);

# Backward-compatible one-argument interface. Historical printed final chain
# and integer return value are retained. Info level 0 remains quiet during
# the search; level 1/2 progress reporting is opt-in via SetInfoLevel.
InstallGlobalFunction(MaxChainOfEssentialDependency, function(sk)
  local result, pathString, x;
  result := MaxChainOfEssentialDependencyWithProgress(sk, rec());
  pathString := "";
  for x in result.path do
    if Length(pathString) > 0 then
      pathString := Concatenation(pathString, " -> ");
    fi;
    pathString := Concatenation(pathString,
      TrueValuePositionsBlistString(x));
  od;
  Print("Maximum Chain Found:", pathString, "\n");
  return result.lower;
end);

# Critical-dependency interface with the same progress options and record.
InstallGlobalFunction(MaxChainCriticalDependenciesWithProgress, function(arg)
  local options;
  if Length(arg) < 1 or Length(arg) > 2 then
    Error("Usage: MaxChainCriticalDependenciesWithProgress(sk[, rec(...)])");
  fi;
  options := rec();
  if Length(arg) = 2 then
    if not IsRecord(arg[2]) then
      Error("Second argument must be an options record");
    fi;
    options := ShallowCopy(arg[2]);
  fi;
  options.criticalDependencies := true;
  return MaxChainOfEssentialDependencyWithProgress(arg[1], options);
end);

# Same integer return convention as MaxChainOfEssentialDependency.
InstallGlobalFunction(MaxChainCriticalDependencies, function(sk)
  local result, pathString, x;
  result := MaxChainCriticalDependenciesWithProgress(sk);
  pathString := "";
  for x in result.path do
    if Length(pathString) > 0 then
      pathString := Concatenation(pathString, " -> ");
    fi;
    pathString := Concatenation(pathString,
      TrueValuePositionsBlistString(x));
  od;
  Print("Maximum Chain Found:", pathString, "\n");
  return result.lower;
end);

# ============================================================================
# Generalized dependency chains.  The old entry points and their result/output
# conventions remain available.  New code uses permutation groups on ORIGINAL
# point labels (including fixed points), and only genuine idempotent images.
# ============================================================================

# Number of retained points in partially intersected point orbits.
BindGlobal("SGPDEC_GD_PartialOrbitSize", function(orbits, V)
  local count, O, n;
  count := 0;
  for O in orbits do
    if Length(O)=1 then continue; fi;
    n := Number(O, p -> V[p]);
    if n < Length(O) then count := count + n; fi;
  od;
  return count;
end);

BindGlobal("SGPDEC_GD_Opt", function(opts, name, default)
  if IsBound(opts.(name)) then return opts.(name); fi;
  return default;
end);

# All iterates contain P. The terminal iterate is normally generated by P
# internally, and contains every admissible Q <= M.  No subgroup enumeration.
BindGlobal("SGPDEC_GD_NormalClosure", function(M, P, stats)
  local Q, N;
  if not IsSubgroup(M,P) then Error("translator group not contained in M"); fi;
  if IsTrivial(P) or P = M then return P; fi;
  Q := M;
  repeat
    if stats <> fail then stats.normalClosures := stats.normalClosures + 1; fi;
    N := NormalClosure(Q,P);
    if N = Q or N = P then return N; fi;
    Q := N;
  until false;
end);
InstallGlobalFunction(GreatestCriticalLowerGroup, function(M,P)
  return SGPDEC_GD_NormalClosure(M,P,fail);
end);

# Implicit regular image inventory (Semigroups 5.3.7 acting methods).
# In a regular transformation semigroup the kernel SCC of any element
# is its regular D-class's kernel set. A compatible image/kernel pair
# in that D-class determines an idempotent of S. Do not materialize the
# other compatible pairs. Never use this routine on a nonregular S.
BindGlobal("SGPDEC_GD_RegularKernelInventory", function(C,S)
  local lo,ro,scc,lookup,tester,creator,rhofunc,i,j,k,rep,pos,e,U,a,t;
  t := Runtime();
  lo := Enumerate(LambdaOrb(S),infinity);
  C.stats.lambdaOrbitMS := Runtime()-t;
  Info(InfoEssentialDependency,2,"Lambda orbit: ",Length(lo)-1," actual images; ",C.stats.lambdaOrbitMS," ms");
  t := Runtime();
  ro := Enumerate(RhoOrb(S),infinity);
  C.stats.rhoOrbitMS := Runtime()-t;
  Info(InfoEssentialDependency,2,"Rho orbit: ",Length(ro)-1," actual kernels; ",C.stats.rhoOrbitMS," ms");
  C.stats.lambdaOrbitSize := Length(lo)-1;
  C.stats.rhoOrbitSize := Length(ro)-1;
  C.kernelOrbit := ro; C.kernelSCCs := OrbSCC(ro);
  scc := C.kernelSCCs; lookup := OrbSCCLookup(ro);
  tester := IdempotentTester(S); creator := IdempotentCreator(S);
  rhofunc := RhoFunc(S); C.imageKernelSCC := [];
  t := Runtime();
  for i in [2..Length(lo)] do
    if Length(lo[i])<=1 then continue; fi;
    rep := EvaluateWord(lo,TraceSchreierTreeForward(lo,i));
    pos := Position(ro,rhofunc(rep));
    if pos=fail then Error("representative kernel missing from RhoOrb"); fi;
    j := lookup[pos]; e := fail;
    for k in scc[j] do
      C.stats.inventoryPairTests := C.stats.inventoryPairTests+1;
      if tester(lo[i],ro[k]) then
        e := creator(lo[i],ro[k]); break;
      fi;
    od;
    if e=fail then Error("regular image has no compatible kernel"); fi;
    U := OnFiniteSet(BaseSet(C.sk),e);
    if ListBlist([1..C.n],U)<>lo[i] or e^2<>e then
      Error("invalid regular-image representative");
    fi;
    if IsBound(C.index[U]) then Error("duplicate LambdaOrb image"); fi;
    a := Length(C.images)+1; C.index[U] := a;
    Add(C.images,U); Add(C.idems,[e]); Add(C.maps,[]);
    Add(C.points,lo[i]); Add(C.imageKernelSCC,j);
    C.stats.representativeIdempotents := C.stats.representativeIdempotents+1;
    if C.stats.representativeIdempotents mod 1000=0 then
      Info(InfoEssentialDependency,2,"Representative idempotents: ",
        C.stats.representativeIdempotents,"; ",Runtime()-t," ms");
    fi;
  od;
  C.stats.representativeMS := Runtime()-t;
end);

# Exact regular-class discovery for arbitrary finite transformation semigroups.
# If a Schreier representative r with image A has a transversal B in the
# image SCC, then r*u (A*u=B) has a power which is an idempotent with
# image B and kernel ker(r). Otherwise search pairs (X*w,A*w) for equality.
# This never assumes regularity of the entire semigroup.
BindGlobal("SGPDEC_GD_PairedImageSeed", function(lo,root,lookup,graph,stats)
  local nodes,seen,parents,letters,head,p,j,a,b,key,k,word,m;
  nodes := [[1,root]]; seen := HashMap(); seen[nodes[1]] := 1;
  parents := [0]; letters := [0]; head := 1; m := lookup[root];
  while head<=Length(nodes) do
    p := nodes[head]; stats.pairedStates := stats.pairedStates+1;
    for j in [1..Length(lo!.gens)] do
      if not IsBound(graph[p[2]][j]) then continue; fi;
      b := graph[p[2]][j];
      if lookup[b]<>m then continue; fi;
      if not IsBound(graph[p[1]][j]) then Error("incomplete image orbit graph"); fi;
      a := graph[p[1]][j]; key := [a,b];
      if a=b then
        word := [j]; k := head;
        while parents[k]<>0 do Add(word,letters[k]); k := parents[k]; od;
        return EvaluateWord(lo,Reversed(word));
      fi;
      if not IsBound(seen[key]) then
        Add(nodes,key); seen[key] := Length(nodes);
        Add(parents,head); Add(letters,j);
      fi;
    od;
    head := head+1;
  od;
  return fail;
end);

BindGlobal("SGPDEC_GD_OrbitClassInventory", function(C,S)
  local lo,ro,ls,rl,graph,creator,rf,t,m,root,rep,ker,b,pos,j,k,last,
        i,e,U,a,seed,compatible;
  t := Runtime(); lo := Enumerate(LambdaOrb(S),infinity);
  C.stats.lambdaOrbitMS := Runtime()-t; C.stats.lambdaOrbitSize := Length(lo)-1;
  Info(InfoEssentialDependency,2,"Lambda orbit: ",Length(lo)-1," actual images; ",C.stats.lambdaOrbitMS," ms");
  ls := OrbSCC(lo); C.lambdaOrbit := lo; C.lambdaLookup := OrbSCCLookup(lo);
  graph := OrbitGraph(lo); creator := IdempotentCreator(S); rf := RhoFunc(S);
  # Rho orbit is deliberately not obtained through SemigroupData(S).
  t := Runtime(); ro := Enumerate(RhoOrb(S),infinity);
  C.stats.rhoOrbitMS := Runtime()-t; C.stats.rhoOrbitSize := Length(ro)-1;
  Info(InfoEssentialDependency,2,"Rho orbit: ",Length(ro)-1," actual kernels; ",C.stats.rhoOrbitMS," ms");
  C.kernelOrbit := ro; C.kernelSCCs := OrbSCC(ro); rl := OrbSCCLookup(ro);
  C.imageKernelSCC := []; C.lambdaPositions := [];
  # Rank is constant within a kernel SCC. A small transversal test uses
  # only the entries at image points, not a scratch array of ambient degree.
  compatible := function(A,K) return Length(Set(List(A,x->K[x])))=Length(A); end;
  t := Runtime();
  for m in [1..Length(ls)] do
    root := ls[m][1];
    # Semigroups' artificial seed is not an actual transformation image.
    if root=1 or Length(lo[root])<=1 then continue; fi;
    rep := EvaluateWord(lo,TraceSchreierTreeForward(lo,root)); ker := rf(rep);
    seed := fail;
    for b in ls[m] do
      C.stats.classSeedTests := C.stats.classSeedTests+1;
      if compatible(lo[b],ker) then seed := rep; break; fi;
    od;
    if seed=fail then
      C.stats.pairedSearches := C.stats.pairedSearches+1;
      seed := SGPDEC_GD_PairedImageSeed(lo,root,C.lambdaLookup,graph,C.stats);
      if seed=fail then
        C.stats.nonregularImageSCCs := C.stats.nonregularImageSCCs+1;
        continue;
      fi;
      ker := rf(seed);
    fi;
    pos := Position(ro,ker);
    if pos=fail then Error("certified regular kernel missing from RhoOrb"); fi;
    j := rl[pos];
    C.stats.regularImageSCCs := C.stats.regularImageSCCs+1;
    last := pos;
    for i in ls[m] do
      e := fail;
      C.stats.inventoryPairTests := C.stats.inventoryPairTests+1;
      if compatible(lo[i],ro[last]) then e := creator(lo[i],ro[last]);
      else
        for k in C.kernelSCCs[j] do
          C.stats.inventoryPairTests := C.stats.inventoryPairTests+1;
          if compatible(lo[i],ro[k]) then last := k; e := creator(lo[i],ro[k]); break; fi;
        od;
      fi;
      if e=fail then Error("certified regular image has no compatible kernel"); fi;
      U := OnFiniteSet(BaseSet(C.sk),e);
      if ListBlist([1..C.n],U)<>lo[i] or e^2<>e then Error("invalid orbit-class representative"); fi;
      if IsBound(C.index[U]) then Error("duplicate orbit-class image"); fi;
      a := Length(C.images)+1; C.index[U] := a;
      Add(C.images,U); Add(C.idems,[e]); Add(C.maps,[]); Add(C.points,lo[i]);
      Add(C.imageKernelSCC,j); Add(C.lambdaPositions,i);
      C.stats.representativeIdempotents := C.stats.representativeIdempotents+1;
      if C.stats.representativeIdempotents mod 1000=0 then
        Info(InfoEssentialDependency,2,"Orbit-class representatives: ",C.stats.representativeIdempotents,"; ",Runtime()-t," ms");
      fi;
    od;
  od;
  C.stats.representativeMS := Runtime()-t;
  Info(InfoEssentialDependency,2,"Regular image SCCs: ",C.stats.regularImageSCCs,
    "; excluded nonregular image SCCs: ",C.stats.nonregularImageSCCs,
    "; paired searches: ",C.stats.pairedSearches,"; paired states: ",C.stats.pairedStates);
end);

# Compute the loop group once per SCC, in compact image coordinates.
# Paths are bijections from the root's sorted image to the target image.
# No LambdaOrbMults, RhoOrbMults or SemigroupData required.
BindGlobal("SGPDEC_GD_LambdaGroup", function(C,S,i)
  local lo,lookup,graph,v,m,root,q,head,a,j,b,p,h,H,g,arr,pts,k,gens,gen;
  if not IsBound(C.lambdaOrbit) then
    lo := Enumerate(LambdaOrb(S),infinity);
    C.lambdaOrbit := lo; C.lambdaLookup := OrbSCCLookup(lo);
  fi;
  lo := C.lambdaOrbit; lookup := C.lambdaLookup;
  if not IsBound(C.lambdaPositions) then C.lambdaPositions := []; fi;
  if not IsBound(C.lambdaPositions[i]) then
    C.lambdaPositions[i] := Position(lo,C.points[i]);
  fi;
  v := C.lambdaPositions[i];
  if v=fail or v=1 then Error("idempotent image missing from LambdaOrb"); fi;
  m := lookup[v];
  if not IsBound(C.lambdaGroups[m]) then
    root := OrbSCC(lo)[m][1]; graph := OrbitGraph(lo);
    C.lambdaPaths[root] := (); q := [root]; head := 1; H := Group(());
    while head<=Length(q) do
      a := q[head]; head := head+1;
      for j in [1..Length(lo!.gens)] do
        if not IsBound(graph[a][j]) then continue; fi;
        b := graph[a][j]; if lookup[b]<>m then continue; fi;
        gen := lo!.gens[j];
        p := PermList(List(lo[a],x->PositionSorted(lo[b],x^gen)));
        if p=fail then Error("nonbijective internal image edge"); fi;
        h := C.lambdaPaths[a]*p;
        if not IsBound(C.lambdaPaths[b]) then
          C.lambdaPaths[b] := h; Add(q,b);
        else
          g := h*C.lambdaPaths[b]^-1;
          if not g in H then H := ClosureGroup(H,g); fi;
        fi;
        C.stats.lambdaGroupEdges := C.stats.lambdaGroupEdges+1;
      od;
    od;
    if Length(q)<>Length(OrbSCC(lo)[m]) then Error("incomplete SCC paths"); fi;
    C.lambdaGroups[m] := H;
    C.stats.lambdaGroupSCCs := C.stats.lambdaGroupSCCs+1;
  fi;
  H := C.lambdaGroups[m];
  if IsTrivial(H) then return H; fi;
  H := H^C.lambdaPaths[v]; pts := C.points[i]; gens := [()];
  for g in GeneratorsOfGroup(H) do
    arr := [1..Maximum(pts)];
    for k in [1..Length(pts)] do arr[pts[k]] := pts[k^g]; od;
    Add(gens,PermList(arr));
  od;
  return Group(gens);
end);

# Online labelled spanning forest. Coordinates are positions in the sorted
# image, not ambient points. weight[i] maps vertex i to its parent. The
# loop group of each component acts on the coordinates of its root.
# For an edge i --p--> j, q=weightPath(i)^-1*p*weightPath(j) is the
# root-to-root bijection. A cycle adds q; a merge transports the entire
# losing root's loop group by conjugation. Union by size bounds depth.
BindGlobal("SGPDEC_GD_LabelledForest", function(n)
  local F,parents,weights,sizes,loops,Find,Join;
  parents := [1..n]; weights := List([1..n],i->());
  sizes := List([1..n],i->1); loops := List([1..n],i->Group(()));
  Find := function(i)
    local p;
    p := ();
    while parents[i]<>i do
      p := p*weights[i]; i := parents[i];
    od;
    return rec(root:=i,p:=p);
  end;
  Join := function(i,j,p)
    local a,b,q,tmp,g;
    a := Find(i); b := Find(j); q := a.p^-1*p*b.p;
    if a.root=b.root then
      if not q in loops[a.root] then
        loops[a.root] := ClosureGroup(loops[a.root],q);
      fi;
      return;
    fi;
    if sizes[a.root]>sizes[b.root] then
      tmp := a; a := b; b := tmp; q := q^-1;
    fi;
    parents[a.root] := b.root; weights[a.root] := q;
    sizes[b.root] := sizes[b.root]+sizes[a.root];
    for g in GeneratorsOfGroup(loops[a.root]) do
      if not g^q in loops[b.root] then
        loops[b.root] := ClosureGroup(loops[b.root],g^q);
      fi;
    od;
    Unbind(loops[a.root]);
  end;
  F := rec(Join:=Join,
    GroupAt:=function(i)
      local a;
      a := Find(i); return loops[a.root]^(a.p^-1);
    end,
    OrderAt:=function(i) return Size(loops[Find(i).root]); end);
  return F;
end);

# Canonical partition signature on W, independent of block numbering.
BindGlobal("SGPDEC_GD_KernelSignature", function(ker,W)
  local labels,sig,next,x,b;
  labels := []; sig := []; next := 0;
  for x in W do
    b := ker[x];
    if not IsBound(labels[b]) then next := next+1; labels[b] := next; fi;
    Add(sig,labels[b]);
  od;
  return sig;
end);

# Exact implicit translator group. Enumerate each admissible kernel only
# once, discard those with no transversal, deduplicate on W, and stream a
# bidirectional labelled star into the spanning forest. Neither the stars
# nor the full transformations need to be stored. For nonregular S the
# explicit inventory provides all actual kernels of the orbit images;
# orbit saturation then gives the same star construction.
BindGlobal("SGPDEC_GD_KernelGroup", function(C,u,v,orbit,M)
  local A,W,r,base,forest,seen,consume,ker,ks,j,b,e,pts,P,g,arr,i,gens,done;
  A := List(orbit,b->C.points[C.index[b]]); W := Union(A);
  r := Length(C.points[v]); base := Position(orbit,C.images[v]);
  if base=fail then Error("base missing from translator orbit"); fi;
  forest := SGPDEC_GD_LabelledForest(Length(A)); seen := HashMap();
  C.stats.graphVertices := C.stats.graphVertices+Length(A);
  consume := function(ker)
    local idx,blocks,center,centerBlocks,sig,p;
    C.stats.kernelCandidates := C.stats.kernelCandidates+1;
    center := fail;
    # The kernels from this D-class all have rank r. An injective
    # restriction to an r-set is therefore exactly a transversal.
    for idx in [1..Length(A)] do
      blocks := List(A[idx],x->ker[x]);
      if Length(Set(blocks))=r then
        center := idx; centerBlocks := blocks; break;
      fi;
    od;
    if center=fail then
      C.stats.kernelNoTransversal := C.stats.kernelNoTransversal+1;
      return false;
    fi;
    sig := SGPDEC_GD_KernelSignature(ker,W);
    if IsBound(seen[sig]) then
      C.stats.kernelDuplicates := C.stats.kernelDuplicates+1;
      return false;
    fi;
    seen[sig] := true;
    C.stats.kernelRestrictions := C.stats.kernelRestrictions+1;
    # The first compatible vertex is the star centre. All later compatible
    # vertices have genuine idempotents of this kernel, by orbit saturation.
    for idx in [center+1..Length(A)] do
      blocks := List(A[idx],x->ker[x]);
      if Length(Set(blocks))<>r then continue; fi;
      p := PermList(List(centerBlocks,x->Position(blocks,x)));
      forest.Join(center,idx,p);
      C.stats.starEdges := C.stats.starEdges+2;
      C.stats.graphEdges := C.stats.graphEdges+2;
      if forest.OrderAt(base)=Size(M) then
        C.stats.kernelFullStops := C.stats.kernelFullStops+1;
        return true;
      fi;
    od;
    return false;
  end;
  done := false;
  if C.inventoryBackend in ["regular-kernel","orbit-classes"] then
    ks := C.kernelSCCs[C.imageKernelSCC[v]];
    # The upper-group orbit consists of L-classes in the same regular D-class.
    Assert(1,ForAll(orbit,b->C.imageKernelSCC[C.index[b]]=C.imageKernelSCC[v]));
    for j in ks do
      if consume(C.kernelOrbit[j]) then done := true; break; fi;
    od;
  else
    # Safe general fallback: explicit idempotents, but implicit edge labels.
    # A kernel need not be compatible with the BASE image, hence use all
    # orbit images, not just the idempotents for v.
    for b in orbit do
      for e in C.idems[C.index[b]] do
        ker := C.rhofunc(e);
        if consume(ker) then done := true; break; fi;
      od;
      if done then break; fi;
    od;
  fi;
  pts := C.points[v]; P := forest.GroupAt(base); gens := [()];
  for g in GeneratorsOfGroup(P) do
    arr := [1..C.n];
    for i in [1..r] do arr[pts[i]] := pts[i^g]; od;
    Add(gens,PermList(arr));
  od;
  P := Group(gens);
  if not IsSubgroup(M,P) or (done and P<>M) then
    Error("invalid kernel translator group");
  fi;
  return P;
end);

# A reusable context: explicit reference inventory or implicit regular
# image/kernel inventory. Full permutator groups are computed lazily.
InstallGlobalFunction(DependencySearchContext, function(arg)
  local sk, opts, C, e, U, i, S, backend, t, inventory, groupBackend;
  if Length(arg)<1 or Length(arg)>2 then
    Error("Usage: DependencySearchContext(sk[,options])");
  fi;
  sk := arg[1]; opts := rec();
  if Length(arg)=2 then opts := arg[2]; fi;
  if not IsRecord(opts) then Error("options must be a record"); fi;
  backend := SGPDEC_GD_Opt(opts,"translatorBackend","graph");
  if not backend in ["graph","skeleton","kernel"] then Error("unknown translatorBackend"); fi;
  C := rec(sk:=sk, n:=DegreeOfSkeleton(sk), images:=[], idems:=[],
    index:=HashMap(), groups:=[], points:=[], pointOrbits:=[], maps:=[],
    simple:=[], prime:=[], backend:=backend, lambdaGroups:=[], lambdaPaths:=[],
    stats:=rec(tests:=0, successfulEdges:=0, translatorComputations:=0,
      orbitCacheHits:=0, groupCacheHits:=0, normalClosures:=0,
      graphEdges:=0, graphVertices:=0, pointOrbitRejects:=0,
      symmetrySkips:=0, states:=0, dominated:=0, boundPrunes:=0,
      restrictedTests:=0, optimisticTests:=0, generalizedTests:=0,
      representativeIdempotents:=0, inventoryPairTests:=0,
      lambdaOrbitMS:=0, rhoOrbitMS:=0, lambdaOrbitSize:=0, rhoOrbitSize:=0,
      representativeMS:=0, inventoryMS:=0, groupPreparationMS:=0,
      kernelCandidates:=0, kernelNoTransversal:=0, kernelRestrictions:=0,
      kernelDuplicates:=0, starEdges:=0, kernelFullStops:=0,
      subsetChildren:=0, scanChildren:=0,
      regularImageSCCs:=0, nonregularImageSCCs:=0, classSeedTests:=0,
      pairedSearches:=0, pairedStates:=0, lambdaGroupSCCs:=0, lambdaGroupEdges:=0));
  S := TransSgp(sk); t := Runtime();
  C.inventoryBackend := "explicit";
  inventory := SGPDEC_GD_Opt(opts,"inventoryBackend","legacy");
  groupBackend := SGPDEC_GD_Opt(opts,"groupBackend","auto");
  if not inventory in ["legacy","explicit","orbit-classes"] then Error("unknown inventoryBackend"); fi;
  if not groupBackend in ["auto","schutz","lambda"] then Error("unknown groupBackend"); fi;
  if inventory="orbit-classes" and backend<>"kernel" then Error("orbit-classes requires kernel translators"); fi;
  if backend="kernel" then
    if C.n<>DegreeOfTransformationSemigroup(S) then
      Error("kernel backend requires the full transformation degree");
    fi;
    C.rhofunc := RhoFunc(S);
    if inventory="orbit-classes" then
      C.inventoryBackend := "orbit-classes";
      SGPDEC_GD_OrbitClassInventory(C,S);
    elif inventory="legacy" and IsRegularSemigroup(S) then
      C.inventoryBackend := "regular-kernel";
      SGPDEC_GD_RegularKernelInventory(C,S);
    fi;
  fi;
  if C.inventoryBackend="explicit" then
    for e in Idempotents(S) do
      U := OnFiniteSet(BaseSet(sk),e);
      # No nontrivial permutation group on a singleton.
      if SizeBlist(U)>1 then
        if not IsBound(C.index[U]) then
          Add(C.images,U); i := Length(C.images); C.index[U] := i;
          Add(C.idems,[]); Add(C.maps,[]);
          Add(C.points,ListBlist([1..C.n],U));
        else i := C.index[U]; fi;
        Add(C.idems[i],e);
      fi;
    od;
    C.stats.representativeIdempotents := Length(C.images);
  fi;
  C.stats.inventoryMS := Runtime()-t;
  if groupBackend="auto" then
    if C.inventoryBackend="orbit-classes" then groupBackend := "lambda";
    else groupBackend := "schutz"; fi;
  fi;
  C.groupBackend := groupBackend;
  C.FullGroup := function(i)
    if not IsBound(C.groups[i]) then
      if C.groupBackend="lambda" then C.groups[i] := SGPDEC_GD_LambdaGroup(C,S,i);
      else C.groups[i] := SchutzenbergerGroup(GreensHClassOfElement(S,C.idems[i][1])); fi;
    fi;
    return C.groups[i];
  end;
  C.PointOrbits := function(i)
    if not IsBound(C.pointOrbits[i]) then
      C.pointOrbits[i] := Orbits(C.FullGroup(i),C.points[i],OnPoints);
    fi;
    return C.pointOrbits[i];
  end;
  C.Prime := function(i)
    if not IsBound(C.prime[i]) then C.prime[i] := IsPrimeInt(Size(C.FullGroup(i))); fi;
    return C.prime[i];
  end;
  C.Simple := function(i)
    if not IsBound(C.simple[i]) then
      C.simple[i] := not IsTrivial(C.FullGroup(i)) and
        (C.Prime(i) or IsSimpleGroup(C.FullGroup(i)));
    fi;
    return C.simple[i];
  end;
  return C;
end);

# Compute the rank-preserving labelled graph. The group G acts transitively
# on the translator images by conjugation after sandwiching, so there are no
# arcs between different SCCs. Each reachable vertex has a return path.
# The p[A] lists are bijections from the BASE V (in sorted point order) to A.
# Edge generators p[A] f p[B]^-1 generate the group of closed walks at V.
# Distinct restrictions are deduplicated before constructing any graph edges.
BindGlobal("SGPDEC_GD_GraphGroup", function(C, u, v, orbit, trans, M)
  local T, f, arr, x, paths, ids, queue, head, A, B, im, i, j, k,
        V, perm, P;
  T := [];
  for f in trans do
    arr := [1..C.n];
    for x in C.points[u] do arr[x] := x^f; od;
    Add(T,Transformation(arr));
  od;
  T := Set(T);
  V := C.points[v]; paths := [V]; ids := HashMap(); ids[V] := 1;
  queue := [1]; head := 1; P := Group(());
  while head <= Length(queue) do
    i := queue[head]; head := head+1; A := paths[i];
    C.stats.graphVertices := C.stats.graphVertices+1;
    for f in T do
      im := List(A,x->x^f); B := Set(im);
      if Length(B) <> Length(V) then continue; fi;
      # f has rank |V|, so B is exactly its image in the translator orbit.
      Assert(1, FiniteSet(B,C.n) in orbit);
      C.stats.graphEdges := C.stats.graphEdges+1;
      if not IsBound(ids[B]) then
        j := Length(paths)+1; ids[B] := j; Add(paths,im); Add(queue,j);
      else j := ids[B]; fi;
      arr := [1..C.n];
      for k in [1..Length(V)] do
        arr[V[k]] := V[Position(paths[j],im[k])];
      od;
      perm := PermList(arr);
      if not perm in P then
        P := ClosureGroup(P,perm);
        if not IsSubgroup(M,P) then Error("invalid graph translator group"); fi;
        if Size(P)=Size(M) then return M; fi;
      fi;
    od;
  od;
  return P;
end);

# Reference backend: exactly the rank-|V| permutator of the translator
# semigroup, with its possibly smaller GAP degree handled explicitly.
BindGlobal("SGPDEC_GD_SkeletonGroup", function(C,v,trans)
  local skJ, n, Y;
  if IsEmpty(trans) then return Group(()); fi;
  skJ := Skeleton(Semigroup(trans)); n := DegreeOfSkeleton(skJ);
  Y := FiniteSet(Filtered(C.points[v],p->p<=n),n);
  if SizeBlist(Y)<=1 then return Group(()); fi;
  # Since V is an idempotent image in this family, Y must occur.
  if not Y in ForwardOrbit(skJ) then Error("translator image missing from skeleton"); fi;
  return PermutatorGroup(skJ,Y);
end);

# Edge object for U -> V.  This is a MONOTONE MAP ON SUBGROUPS, not a group
# homomorphism. Evaluate lazily. Equal subset orbits yield equal P and Q.
# Public methods: .Translator(G), .Essential(G), .Critical(G), .Evaluate(G).
# Evaluate returns an entry with P, orbit and (when requested) cached Q.
InstallGlobalFunction(DependencyGroupMap, function(C,U,V)
  local u,v,E;
  if not IsProperFiniteSubset(U,V) or not IsBound(C.index[U])
      or not IsBound(C.index[V]) then Error("expected nested idempotent images"); fi;
  u := C.index[U]; v := C.index[V];
  if IsBound(C.maps[u][v]) then return C.maps[u][v]; fi;
  E := rec(upper:=U, lower:=V, entries:=[], inputs:=[]);
  E.Evaluate := function(G)
    local entry, orbit, b, trans, M, input;
    if not IsSubgroup(C.FullGroup(u),G) then Error("G is not an upper subgroup"); fi;
    C.stats.tests := C.stats.tests+1;
    for input in E.inputs do
      if input.G=G then
        C.stats.groupCacheHits := C.stats.groupCacheHits+1;
        return input.entry;
      fi;
    od;
    if IsTrivial(G) or IsTrivial(C.FullGroup(v)) or
      SGPDEC_GD_PartialOrbitSize(Orbits(G,C.points[u],OnPoints),V)<2 then
      C.stats.pointOrbitRejects := C.stats.pointOrbitRejects+1;
      entry := rec(P:=Group(()),orbit:=[]);
    else
      orbit := Set(Enumerate(Orb(G,V,OnFiniteSet)));
      for entry in E.entries do
        if entry.orbit=orbit then
          C.stats.orbitCacheHits := C.stats.orbitCacheHits+1;
          Add(E.inputs,rec(G:=G,entry:=entry));
          if G=C.FullGroup(u) then E.fullP := entry.P; fi;
          return entry;
        fi;
      od;
      for b in orbit do
        if not IsBound(C.index[b]) then Error("idempotent-image orbit not closed"); fi;
      od;
      M := C.FullGroup(v);
      C.stats.translatorComputations := C.stats.translatorComputations+1;
      if C.backend="kernel" then
        entry := rec(P:=SGPDEC_GD_KernelGroup(C,u,v,orbit,M),orbit:=orbit);
      else
        trans := [];
        for b in orbit do Append(trans,C.idems[C.index[b]]); od;
        if C.backend="graph" then
          entry := rec(P:=SGPDEC_GD_GraphGroup(C,u,v,orbit,trans,M),orbit:=orbit);
        else
          entry := rec(P:=SGPDEC_GD_SkeletonGroup(C,v,trans),orbit:=orbit);
        fi;
      fi;
      if not IsSubgroup(M,entry.P) then Error("translator P not contained in M"); fi;
      Add(E.entries,entry);
    fi;
    Add(E.inputs,rec(G:=G,entry:=entry));
    if G=C.FullGroup(u) then E.fullP := entry.P; fi;
    return entry;
  end;
  E.Translator := G -> E.Evaluate(G).P;
  E.Essential := G -> E.Evaluate(G).P;
  E.CriticalEntry := function(entry)
    local M;
    if not IsBound(entry.Q) then
      M := C.FullGroup(v);
      if IsTrivial(entry.P) or entry.P=M then entry.Q := entry.P;
      elif C.Simple(v) then entry.Q := M;
      elif IsBound(entry.firstClosure) then
        entry.Q := SGPDEC_GD_NormalClosure(entry.firstClosure,entry.P,C.stats);
      else entry.Q := SGPDEC_GD_NormalClosure(M,entry.P,C.stats); fi;
    fi;
    return entry.Q;
  end;
  E.Critical := G -> E.CriticalEntry(E.Evaluate(G));
  C.maps[u][v] := E;
  return E;
end);

InstallGlobalFunction(GreatestEssentialDependencyGroup,function(sk,U,G,V)
  return DependencyGroupMap(DependencySearchContext(sk),U,V).Essential(G);
end);
InstallGlobalFunction(GreatestCriticalDependencyGroup,function(sk,U,G,V)
  return DependencyGroupMap(DependencySearchContext(sk),U,V).Critical(G);
end);

# Search driver. The only exact search vertices are (image, actual group).
# Restricted mode is a fast special case in which the group is always M(U).
# The optimistic graph and joins are upper bounds ONLY, never witnesses.
BindGlobal("SGPDEC_GD_Search", function(sk,opts,critical)
  local C, start, upper, ceiling, target, best, bestPath, bestGroups,
    stopReason, phase, phaseStart, restrictedBudget, maxTests, timeLimit,
    heartbeat, file, out, Report, PathText, Improve, CheckStop, TestEdge,
    candidates, ranks, rankBound, R, supports, allFull, restrictedOnly,
    useSymmetry, optimisticGraph, optimisticJoin, refineGraph, prune,
    Children, LocalBound, BuildOptimistic, JoinRelaxation, frontier, Visit,
    RunPhase, RunRestricted, i, result, complete, ids, f, e, depName, graphBuilt,
    restrictedBest, restrictedFinished, restrictedAttempted, childlists,
    phaseBudgetHit, modeName, U, st, requestedUpper, useHolonomy, prepStart, smallSubsets, useRankUpper;
  if not IsRecord(opts) then Error("options must be a record"); fi;
  start := Runtime(); depName := "essential";
  if critical then depName := "critical"; fi;
  restrictedOnly := SGPDEC_GD_Opt(opts,"restrictedOnly",false);
  restrictedBudget := SGPDEC_GD_Opt(opts,"restrictedBudget",100);
  maxTests := SGPDEC_GD_Opt(opts,"maxTests",infinity);
  timeLimit := SGPDEC_GD_Opt(opts,"timeLimitMS",infinity);
  heartbeat := SGPDEC_GD_Opt(opts,"heartbeatPairs",100);
  target := SGPDEC_GD_Opt(opts,"targetLower",infinity);
  useSymmetry := SGPDEC_GD_Opt(opts,"orbitRepresentatives",true);
  optimisticGraph := SGPDEC_GD_Opt(opts,"optimisticGraph",true);
  optimisticJoin := SGPDEC_GD_Opt(opts,"optimisticJoin",false);
  refineGraph := SGPDEC_GD_Opt(opts,"refineOptimisticGraph",false);
  prune := SGPDEC_GD_Opt(opts,"prune",true);
  if not ForAll([restrictedOnly,useSymmetry,optimisticGraph,optimisticJoin,
                  refineGraph,prune],IsBool) then Error("boolean option expected"); fi;
  if not ForAll([restrictedBudget,maxTests,timeLimit,target],
       x->x=infinity or (IsInt(x) and x>=0)) or
       not IsInt(heartbeat) or heartbeat<0 then Error("invalid limit option"); fi;
  if target=0 then Error("targetLower must be positive"); fi;
  upper := Maximum(0,DegreeOfSkeleton(sk)-1);
  useHolonomy := SGPDEC_GD_Opt(opts,"useHolonomy",HasGroupComponents(sk));
  if not IsBool(useHolonomy) then Error("useHolonomy must be boolean"); fi;
  if useHolonomy then
    upper := Minimum(upper,Length(Filtered(GroupComponents(sk),
      lev->ForAny(lev,g->not IsTrivial(g)))));
  fi;
  requestedUpper := SGPDEC_GD_Opt(opts,"certifiedUpper",upper);
  if not IsInt(requestedUpper) or requestedUpper<0 or
     requestedUpper>Maximum(0,DegreeOfSkeleton(sk)-1) then
    Error("certifiedUpper must be a proven complexity upper bound in [0,n-1]");
  fi;
  upper := Minimum(upper,requestedUpper);
  ceiling := SGPDEC_GD_Opt(opts,"certifiedChainUpper",upper);
  if not IsInt(ceiling) or ceiling<0 then Error("invalid certifiedChainUpper"); fi;
  ceiling := Minimum(ceiling,upper);
  best := 0; bestPath := []; bestGroups := []; stopReason := fail;
  file := SGPDEC_GD_Opt(opts,"progressFile",fail);
  if file<>fail then
    if not IsString(file) then Error("progressFile must be filename"); fi;
    out := OutputTextFile(file,false);
    if out=fail then Error("cannot open progressFile"); fi;
    SetPrintFormattingStatus(out,false);
    PrintTo(out,"# SgpDec generalized ",depName,"-dependency progress\n");
    CloseStream(out);
  fi;
  Report := function(level,message)
    local stream;
    Info(InfoEssentialDependency,level,message);
    if file<>fail then
      stream := OutputTextFile(file,true);
      if stream=fail then Error("cannot append progressFile"); fi;
      SetPrintFormattingStatus(stream,false); PrintTo(stream,message,"\n");
      CloseStream(stream);
    fi;
  end;
  PathText := function(path)
    return JoinStringsWithSeparator(List(path,TrueValuePositionsBlistString)," -> ");
  end;
  # Avoid even idempotent enumeration if an externally certified bound is 0.
  modeName := "general"; if restrictedOnly then modeName := "restricted"; fi;
  if ceiling=0 then
    return rec(lower:=0,upper:=upper,exact:=upper=0,chainUpper:=0,
      chainExact:=true,targetReached:=false,stopReason:="chain-ceiling",
      path:=[],witnessGroups:=[],identities:=[],tests:=0,successfulEdges:=0,
      exhausted:=false,elapsedMS:=Runtime()-start,
      restrictedLower:=0,restrictedFinished:=false,restrictedAttempted:=false,
      scope:=modeName,
      stats:=rec());
  fi;
  Report(2,Concatenation("Preparing generalized ",depName," search: idempotent images"));
  C := DependencySearchContext(sk,opts); st := C.stats;
  smallSubsets := SGPDEC_GD_Opt(opts,"smallSubsetChildren",C.backend="kernel");
  if not IsBool(smallSubsets) then Error("smallSubsetChildren must be boolean"); fi;
  # Group-bearing idempotent images only. Preparing all full groups is a cost
  # of the automatic global support ceiling; no translator group is built here.
  prepStart := Runtime();
  candidates := Filtered([1..Length(C.images)],i->not IsTrivial(C.FullGroup(i)));
  st.groupPreparationMS := Runtime()-prepStart;
  Report(2,Concatenation("Inventory backend=",C.inventoryBackend,
    "; translator backend=",C.backend,"; group backend=",C.groupBackend,"; inventory ms=",String(st.inventoryMS),
    "; full groups ms=",String(st.groupPreparationMS)));
  ranks := Set(List(candidates,i->SizeBlist(C.images[i])));
  # The nonaperiodic regular J-depth upper bound for complexity is at
  # most the number of ranks supporting nontrivial groups: distinct
  # regular J-classes comparable strictly in J-order have distinct ranks.
  # Unlike a conjectural chain ceiling this is a certified complexity bound.
  useRankUpper := SGPDEC_GD_Opt(opts,"useRankUpper",C.backend="kernel");
  if not IsBool(useRankUpper) then Error("useRankUpper must be boolean"); fi;
  if useRankUpper then
    upper := Minimum(upper,Length(ranks)); ceiling := Minimum(ceiling,upper);
  fi;
  st.groupBearingRanks := Length(ranks);
  rankBound := []; R := []; supports := []; childlists := [];
  for i in candidates do
    rankBound[i] := Number(ranks,r->r<=SizeBlist(C.images[i]));
    supports[i] := Length(MovedPoints(C.FullGroup(i)));
    R[i] := rankBound[i];
    if not critical then R[i] := Minimum(R[i],supports[i]-1); fi;
  od;
  if IsEmpty(candidates) then ceiling := 0;
  else ceiling := Minimum(ceiling,Maximum(List(candidates,i->R[i]))); fi;
  # In the simple (critical) or prime-order (essential) special case no
  # proper nontrivial canonical group can arise from a full upper group.
  allFull := false;
  if not restrictedOnly and ceiling>0 and SGPDEC_GD_Opt(opts,"fullGroupShortcut",true) then
    if critical then allFull := ForAll(candidates,C.Simple);
    else allFull := ForAll(candidates,C.Prime); fi;
  fi;
  Report(2,Concatenation("Prepared ",String(Length(candidates)),
    " group-bearing images; complexity upper=",String(upper),
    "; chain ceiling=",String(ceiling),"; all-full shortcut=",String(allFull)));
  phase := "prepare"; phaseStart := 0; phaseBudgetHit := false;
  restrictedBest := 0; restrictedFinished := false; restrictedAttempted := false;
  graphBuilt := false; complete := false;
  CheckStop := function()
    if best>=ceiling then stopReason := "chain-ceiling";
    elif best>=target then stopReason := "target";
    elif st.tests>=maxTests then stopReason := "test-budget";
    elif Runtime()-start>=timeLimit then stopReason := "time-budget";
    elif phase="restricted" and not restrictedOnly and not allFull and
        st.tests-phaseStart>=restrictedBudget then phaseBudgetHit := true;
    fi;
    return stopReason<>fail or phaseBudgetHit;
  end;
  Improve := function(path,groups)
    if Length(path)>best then
      best := Length(path); bestPath := ShallowCopy(path);
      bestGroups := ShallowCopy(groups);
      if best>ceiling then Error("certified chain ceiling contradicted by witness"); fi;
      Report(1,Concatenation("NEW CERTIFIED LOWER BOUND ",String(best),"/",
        String(upper)," after ",String(st.tests)," edge tests (",
        String(Runtime()-start)," ms)"));
      Report(1,Concatenation("Witness: ",PathText(bestPath)));
      Report(1,Concatenation("Witness group orders: ",String(List(bestGroups,Size))));
    fi;
    CheckStop();
  end;
  TestEdge := function(u,v,G)
    local E, entry;
    E := DependencyGroupMap(C,C.images[u],C.images[v]);
    entry := E.Evaluate(G);
    if phase="restricted" then st.restrictedTests := st.restrictedTests+1;
    elif phase="optimistic" then st.optimisticTests := st.optimisticTests+1;
    else st.generalizedTests := st.generalizedTests+1; fi;

    if heartbeat>0 and st.tests mod heartbeat=0 then
      Report(2,Concatenation("HEARTBEAT ",String(st.tests),
        " completed edge tests; best lower=",String(best),"/",String(upper),
        "; elapsed=",String(Runtime()-start)," ms"));
    fi;
    return rec(edge:=E,entry:=entry);
  end;
  Children := function(u)
    local r,subset,V,v;
    if not IsBound(childlists[u]) then
      # Exact subset enumeration is cheaper than scanning all group-bearing
      # images when the upper rank is small. Hash lookup in the SAME image
      # inventory, followed by the same group-bearing test. No heuristic.
      if smallSubsets and Length(C.points[u])<=10 and
         2^Length(C.points[u])<Length(candidates) then
        st.subsetChildren := st.subsetChildren+1;
        childlists[u] := [];
        for r in ranks do
          if r>=Length(C.points[u]) then break; fi;
          for subset in Combinations(C.points[u],r) do
            V := FiniteSet(subset,C.n);
            if IsBound(C.index[V]) then
              v := C.index[V];
              if IsBound(rankBound[v]) then Add(childlists[u],v); fi;
            fi;
          od;
        od;
      else
        st.scanChildren := st.scanChildren+1;
        childlists[u] := Filtered(candidates,v->
          IsProperFiniteSubset(C.images[u],C.images[v]));
      fi;
      # Long continuation first, smaller rank first when tied.
      Sort(childlists[u],function(a,b)
        if R[a]<>R[b] then return R[a]>R[b]; fi;
        if SizeBlist(C.images[a])<>SizeBlist(C.images[b]) then
          return SizeBlist(C.images[a])<SizeBlist(C.images[b]); fi;
        return a<b;
      end);
    fi;
    return childlists[u];
  end;
  LocalBound := function(u,G)
    local r;
    r := R[u];
    if not critical then r := Minimum(r,Length(MovedPoints(G))-1); fi;
    return r;
  end;
  # Cheap optimistic image DAG. Can optionally refine by evaluating full
  # group edges, but the default does not spend new translator computations.
  BuildOptimistic := function()
    local order,u,v,d,r,val,E,test;
    order := ShallowCopy(candidates);
    Sort(order,function(a,b)
      if SizeBlist(C.images[a])<>SizeBlist(C.images[b]) then
        return SizeBlist(C.images[a])<SizeBlist(C.images[b]); fi;
      return a<b;
    end);
    for u in order do
      r := 1;
      for v in Children(u) do
        if CheckStop() then return false; fi;
        d := SGPDEC_GD_PartialOrbitSize(C.PointOrbits(u),C.images[v]);
        if d<2 then continue; fi;
        if IsBound(C.maps[u][v]) and IsBound(C.maps[u][v].fullP) and
          IsTrivial(C.maps[u][v].fullP) then continue; fi;
        if refineGraph then
          test := TestEdge(u,v,C.FullGroup(u));
          if IsTrivial(test.entry.P) then continue; fi;
        fi;
        val := R[v];
        if not critical then val := Minimum(val,d-1); fi;
        r := Maximum(r,1+val);
      od;
      R[u] := Minimum(R[u],r);
    od;
    if not IsEmpty(candidates) then ceiling := Minimum(ceiling,
      Maximum(List(candidates,u->R[u]))); fi;
    if best>ceiling then Error("optimistic bound below witness"); fi;
    graphBuilt := true;
    Report(2,Concatenation("Optimistic image graph: chain ceiling=",String(ceiling)));
    CheckStop(); return true;
  end;
  # Optional target-directed relaxation: join delivered groups at a fixed
  # image and depth. NEVER use an optimistic group as a witness. A missing
  # layer is a certificate of nonexistence, even when joins were spurious.
  JoinRelaxation := function()
    local cur,next,depth,wanted,u,v,d,test,P,Q,any;
    wanted := best+1; if wanted>ceiling then return; fi;
    cur := []; for u in candidates do cur[u] := C.FullGroup(u); od;
    for depth in [1..wanted-1] do
      next := []; any := false;
      for u in candidates do
        if not IsBound(cur[u]) or depth+LocalBound(u,cur[u])-1<wanted then continue; fi;
        for v in Children(u) do
          if CheckStop() then return; fi;
          if depth+R[v]<wanted then continue; fi;
          d := SGPDEC_GD_PartialOrbitSize(Orbits(cur[u],C.points[u],OnPoints),C.images[v]);
          if d<2 or (not critical and depth+d-1<wanted) then continue; fi;
          test := TestEdge(u,v,cur[u]); P := test.entry.P;
          if IsTrivial(P) then continue; fi;
          Q := P;
          if critical and depth+1<wanted then Q := test.edge.CriticalEntry(test.entry); fi;
          if IsBound(next[v]) then
            next[v] := Group(Concatenation(GeneratorsOfGroup(next[v]),GeneratorsOfGroup(Q)));
          else next[v] := Q; fi;
          any := true;
        od;
      od;
      if not any then
        ceiling := Minimum(ceiling,wanted-1);
        if best>ceiling then Error("optimistic join bound below witness"); fi;
        Report(2,Concatenation("Optimistic join: no chain of length ",String(depth+1)));
        CheckStop(); return;
      fi;
      cur := next;
    od;
  end;
  # Depth-first forward dynamic programming with a Pareto frontier per image.
  # Only (actual group, prefix length) pairs are recorded; no group joins.
  # A dominating previously visited state is already explored, or can only
  # have been pruned using an incumbent no larger than the current incumbent.
  Visit := function(u,G,path,groups)
    local depth,v,d,orbits,seen,test,P,Q,childBound,entry,childPath;
    if CheckStop() then return; fi;
    Improve(path,groups); if CheckStop() then return; fi;
    depth := Length(path);
    if prune and depth+LocalBound(u,G)-1<=best then
      st.boundPrunes := st.boundPrunes+1; return;
    fi;
    if not IsBound(frontier[u]) then frontier[u] := []; fi;
    if prune and ForAny(frontier[u],a->a.depth>=depth and IsSubgroup(a.G,G)) then
      st.dominated := st.dominated+1; return;
    fi;
    if prune then frontier[u] := Filtered(frontier[u],a->
      not (depth>=a.depth and IsSubgroup(G,a.G))); fi;
    Add(frontier[u],rec(G:=G,depth:=depth)); st.states := st.states+1;
    orbits := Orbits(G,C.points[u],OnPoints); seen := [];
    for v in Children(u) do
      if CheckStop() then return; fi;
      if useSymmetry and C.images[v] in seen then
        st.symmetrySkips := st.symmetrySkips+1; continue;
      fi;
      d := SGPDEC_GD_PartialOrbitSize(orbits,C.images[v]);
      if d<2 then st.pointOrbitRejects := st.pointOrbitRejects+1; continue; fi;
      childBound := R[v];
      if not critical then childBound := Minimum(childBound,d-1); fi;
      if prune and depth+childBound<=best then
        st.boundPrunes := st.boundPrunes+1; continue;
      fi;
      test := TestEdge(u,v,G); entry := test.entry; P := entry.P;
      if useSymmetry then seen := Union(seen,entry.orbit); fi;
      if IsTrivial(P) then continue; fi;
      childPath := Concatenation(path,[C.images[v]]);
      st.successfulEdges := st.successfulEdges+1;
      # A nontrivial P certifies the terminal level in EITHER mode.
      # Defer normal closure until further continuation can improve best.
      Improve(childPath,Concatenation(groups,[P]));
      if CheckStop() then return; fi;
      if prune and depth+childBound<=best then
        st.boundPrunes := st.boundPrunes+1; continue;
      fi;
      Q := P;
      if critical then Q := test.edge.CriticalEntry(entry); fi;
      if CheckStop() then return; fi;
      Visit(v,Q,childPath,Concatenation(groups,[Q]));
    od;
  end;
  RunPhase := function(name)
    local u,order;
    phase := name; phaseStart := st.tests; phaseBudgetHit := false;
    frontier := []; order := ShallowCopy(candidates);
    Sort(order,function(a,b)
      if R[a]<>R[b] then return R[a]>R[b]; fi;
      if SizeBlist(C.images[a])<>SizeBlist(C.images[b]) then
        return SizeBlist(C.images[a])<SizeBlist(C.images[b]); fi;
      return a<b;
    end);
    for u in order do
      if CheckStop() then return false; fi;
      if prune and R[u]<=best then st.boundPrunes:=st.boundPrunes+1; continue; fi;
      Visit(u,C.FullGroup(u),[C.images[u]],[C.FullGroup(u)]);
    od;
    return not CheckStop();
  end;
  # Restricted search is ordinary image-only DP, evaluated in increasing
  # rank order. Every successful edge delivers the entire lower M(V), so
  # each image's longest suffix is solved once. A capped pass may stop
  # early and leave certified witnesses and cached transfers for fallback.
  RunRestricted := function()
    local order, lengths, child, u,v,desc,d,test,P,Q,entry,seen, path,groups,w,core;
    phase := "restricted"; phaseStart := st.tests; phaseBudgetHit := false;
    order := ShallowCopy(candidates); lengths := []; child := [];
    Sort(order,function(a,b)
      if SizeBlist(C.images[a])<>SizeBlist(C.images[b]) then
        return SizeBlist(C.images[a])<SizeBlist(C.images[b]); fi;
      return a<b;
    end);
    for u in order do
      if CheckStop() then return false; fi;
      lengths[u] := 1; child[u] := fail; st.states := st.states+1;
      if R[u]<=1 then continue; fi;
      desc := ShallowCopy(Children(u));
      Sort(desc,function(a,b)
        if lengths[a]<>lengths[b] then return lengths[a]>lengths[b]; fi;
        return a<b;
      end);
      seen := [];
      for v in desc do
        if CheckStop() then return false; fi;
        # Suffixes have already been computed exactly in this restricted DP.
        if lengths[v]+1<=lengths[u] then break; fi;
        if useSymmetry and C.images[v] in seen then
          st.symmetrySkips := st.symmetrySkips+1; continue; fi;
        d := SGPDEC_GD_PartialOrbitSize(C.PointOrbits(u),C.images[v]);
        if d<2 then st.pointOrbitRejects := st.pointOrbitRejects+1; continue; fi;
        if not critical and supports[v]>d then
          # Full essential lower group would move too many points.
          st.boundPrunes := st.boundPrunes+1; continue; fi;
        core := Flat(Filtered(C.PointOrbits(u),
          O -> ForAll(O,x->C.images[v][x])));
        if (not critical and ForAny(MovedPoints(C.FullGroup(v)),x->x in core)) or
           (critical and ForAny(C.PointOrbits(v), O->Length(O)>1 and
              ForAll(O,x->x in core))) then
          # Complete upper orbits are fixed by every translator. In the
          # critical case a whole lower nontrivial orbit fixed by P remains
          # fixed under every conjugate in M(V).
          st.boundPrunes := st.boundPrunes+1; continue;
        fi;
        test := TestEdge(u,v,C.FullGroup(u)); entry := test.entry; P := entry.P;
        if useSymmetry then seen := Union(seen,entry.orbit); fi;
        if IsTrivial(P) then continue; fi;
        Q := P;
        if critical then
          if P=C.FullGroup(v) or C.Simple(v) then Q := C.FullGroup(v);
          else
            if not IsBound(entry.firstClosure) then
              st.normalClosures := st.normalClosures+1;
              entry.firstClosure := NormalClosure(C.FullGroup(v),P);
            fi;
            Q := entry.firstClosure;
          fi;
        fi;
        if Q<>C.FullGroup(v) then continue; fi;
        st.successfulEdges := st.successfulEdges+1;
        lengths[u] := 1+lengths[v]; child[u] := v;
        path := []; groups := []; w := u;
        while w<>fail do
          Add(path,C.images[w]); Add(groups,C.FullGroup(w)); w := child[w];
        od;
        Improve(path,groups);
        # desc is sorted by exact suffix length: no later edge can do better.
        break;
      od;
    od;
    return not CheckStop();
  end;
  # A certified lower bound of 1 costs no translator tests. This matters for
  # degree 2, prime-order groups, and zero test budgets.
  if not IsEmpty(candidates) then
    i := candidates[1]; Improve([C.images[i]],[C.FullGroup(i)]);
  fi;
  if not CheckStop() and (restrictedOnly or allFull or restrictedBudget>0) then
    restrictedAttempted := true;
    restrictedFinished := RunRestricted(); restrictedBest := best;
    if restrictedOnly or allFull then
      if restrictedFinished then complete := true; fi;
    fi;
  fi;
  phaseBudgetHit := false; phase := "optimistic";
  if not complete and not CheckStop() and not restrictedOnly and not allFull then
    if optimisticGraph and prune then BuildOptimistic(); fi;
    if optimisticJoin and prune and not CheckStop() then JoinRelaxation(); fi;
    if not CheckStop() then complete := RunPhase("general"); fi;
  fi;
  # An exhausted exact search determines the maximum CHAIN length, not
  # necessarily complexity. The historical upper/exact fields retain their
  # complexity semantics. A target or budget stop is explicitly distinct.
  if complete then ceiling := best; stopReason := "exhausted"; fi;
  if stopReason=fail then
    if best=ceiling then stopReason := "chain-ceiling";
    else stopReason := "stopped"; fi;
  fi;
  ids := [];
  for U in bestPath do
    e := C.idems[C.index[U]][1];
    if not IsEmpty(ids) then f := ids[Length(ids)]; e := f*e*f; fi;
    if e*e<>e or OnFiniteSet(BaseSet(sk),e)<>U then
      Error("failed to reconstruct witness identity"); fi;
    Add(ids,e);
  od;
  modeName := "general"; if restrictedOnly then modeName := "restricted"; fi;
  result := rec(lower:=best,upper:=upper,exact:=best=upper,
    chainUpper:=ceiling,chainExact:=best=ceiling,targetReached:=target<>infinity and best>=target,
    stopReason:=stopReason,path:=bestPath,witnessGroups:=bestGroups,identities:=ids,
    tests:=st.tests,successfulEdges:=st.successfulEdges,exhausted:=complete,
    elapsedMS:=Runtime()-start,restrictedLower:=restrictedBest,
    restrictedFinished:=restrictedFinished,restrictedAttempted:=restrictedAttempted,
    allFullShortcut:=allFull,optimisticGraphBuilt:=graphBuilt,scope:=modeName,
    inventoryBackend:=C.inventoryBackend,translatorBackend:=C.backend,groupBackend:=C.groupBackend,
    stats:=ShallowCopy(st));
  Report(2,Concatenation("FINISHED: ",String(best)," <= c(S) <= ",String(upper),
    "; chain upper=",String(ceiling),"; chain exact=",String(result.chainExact),
    "; reason=",stopReason,"; tests=",String(st.tests),
    "; elapsed=",String(result.elapsedMS)," ms"));
  return result;
end);

InstallGlobalFunction(MaxChainOfEssentialDependencyGeneralWithProgress,function(arg)
  if Length(arg)=1 then return SGPDEC_GD_Search(arg[1],rec(),false); fi;
  if Length(arg)=2 then return SGPDEC_GD_Search(arg[1],arg[2],false); fi;
  Error("Usage: MaxChainOfEssentialDependencyGeneralWithProgress(sk[,options])");
end);
InstallGlobalFunction(MaxChainCriticalDependenciesGeneralWithProgress,function(arg)
  if Length(arg)=1 then return SGPDEC_GD_Search(arg[1],rec(),true); fi;
  if Length(arg)=2 then return SGPDEC_GD_Search(arg[1],arg[2],true); fi;
  Error("Usage: MaxChainCriticalDependenciesGeneralWithProgress(sk[,options])");
end);
InstallGlobalFunction(MaxChainOfEssentialDependencyGeneral,function(sk)
  local r;
  r := MaxChainOfEssentialDependencyGeneralWithProgress(sk);
  Print("Maximum Chain Found:",JoinStringsWithSeparator(List(r.path,TrueValuePositionsBlistString)," -> "),"\n");
  return r.lower;
end);
InstallGlobalFunction(MaxChainCriticalDependenciesGeneral,function(sk)
  local r;
  r := MaxChainCriticalDependenciesGeneralWithProgress(sk);
  Print("Maximum Chain Found:",JoinStringsWithSeparator(List(r.path,TrueValuePositionsBlistString)," -> "),"\n");
  return r.lower;
end);
