#############################################################################
##
## lowerbound.gd           SgpDec package
##
## Copyright (C) 2023
##
## Thomas Gao, Chrystopher L. Nehaniv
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
  # A translator must satisfy X1*f = X*f, not just X*f in the orbit.
  CalI2 := Filtered(CalI2,
    f -> OnFiniteSet(x1, f) = OnFiniteSet(BaseSet(sk), f));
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
