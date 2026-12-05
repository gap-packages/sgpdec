# Experimental FL orbit-relative operations. Not loaded by SgpDec.
# All computations use GAP right actions. No new public API declarations.
SgpDecFLResearch := rec();;

SgpDecFLResearch.OrbitChain := function(G, x)
  local S, chain, C, H;
  S := Stabilizer(G, x);
  chain := [G];
  for C in ChiefSeries(G) do
    H := Group(Concatenation([One(G)], GeneratorsOfGroup(C),
                            GeneratorsOfGroup(S)));
    if H <> Last(chain) then Add(chain, H); fi;
  od;
  return chain;
end;;

SgpDecFLResearch.System := function(chain)
  local i, ts;
  if IsEmpty(chain) then Error("nonempty subgroup chain required"); fi;
  ts := [];
  for i in [1..Length(chain)-1] do
    if not IsSubgroup(chain[i], chain[i+1]) then
      Error("not a descending subgroup chain");
    fi;
    Add(ts, RightTransversal(chain[i], chain[i+1]));
  od;
  return rec(chain := ShallowCopy(chain), transversals := ts,
             identityPositions := List(ts, t -> PositionCanonical(t, One(chain[1]))),
             cardinality := Index(chain[1], Last(chain)));
end;;

SgpDecFLResearch.Rep := function(sys, i, j)
  if j = sys.identityPositions[i] then return One(sys.chain[1]); fi;
  return sys.transversals[i][j];
end;;

SgpDecFLResearch.Sift := function(sys, g)
  local r, coords, i, j, t;
  if not g in sys.chain[1] then Error("element outside top group"); fi;
  r := g;
  coords := [];
  for i in [1..Length(sys.transversals)] do
    j := PositionCanonical(sys.transversals[i], r);
    Add(coords, j);
    t := SgpDecFLResearch.Rep(sys, i, j);
    r := r*t^-1;
  od;
  return rec(coords := coords, residual := r);
end;;

SgpDecFLResearch.Decode := function(sys, coords)
  local i, r;
  if Length(coords) <> Length(sys.transversals) then
    Error("coordinate length mismatch");
  fi;
  r := One(sys.chain[1]);
  for i in [1..Length(coords)] do
    r := SgpDecFLResearch.Rep(sys, i, coords[i])*r;
  od;
  return r;
end;;

SgpDecFLResearch.ActionAt := function(sys, coords, g)
  local a, out, i, z, j;
  if not g in sys.chain[1] then Error("element outside top group"); fi;
  if Length(coords) <> Length(sys.transversals) then
    Error("coordinate length mismatch");
  fi;
  a := g;
  out := [];
  for i in [1..Length(coords)] do
    z := SgpDecFLResearch.Rep(sys, i, coords[i])*a;
    j := PositionCanonical(sys.transversals[i], z);
    Add(out, j);
    a := z*SgpDecFLResearch.Rep(sys, i, j)^-1;
  od;
  return out;
end;;

# Indexed family, not a list of all coordinate lifts. No scan of G/H.
SgpDecFLResearch.Lifts := function(sys, x, y)
  local G, H, S, g, tr;
  G := sys.chain[1]; H := Last(sys.chain); S := Stabilizer(G, x);
  if not IsSubgroup(S, H) then Error("bottom group does not fix point"); fi;
  g := RepresentativeAction(G, x, y, OnPoints);
  if g = fail then return fail; fi;
  tr := RightTransversal(S, H);
  return rec(count := Index(S,H),
             at := function(i)
               return SgpDecFLResearch.Sift(sys,tr[i]*g).coords;
             end);
end;;

SgpDecFLResearch.Coupling := function(G, A, B)
  local a, b, KA, KB, N, D, q;
  A := Set(A); B := Set(B);
  if IsEmpty(A) or IsEmpty(B) or
     not ForAll(GeneratorsOfGroup(G), g -> OnSets(A,g)=A and OnSets(B,g)=B) then
    Error("nonempty invariant sets required");
  fi;
  a := ActionHomomorphism(G,A,OnPoints);
  b := ActionHomomorphism(G,B,OnPoints);
  KA := Kernel(a); KB := Kernel(b);
  D := Intersection(KA,KB);
  N := Group(Concatenation([One(G)],GeneratorsOfGroup(KA),GeneratorsOfGroup(KB)));
  q := NaturalHomomorphismByNormalSubgroup(G,N);
  return rec(actionA:=a, actionB:=b, kernelA:=KA, kernelB:=KB,
             jointKernel:=D, productKernel:=N, quotientMap:=q,
             quotient:=Image(q), quotientSize:=Index(G,N));
end;;

# Baseline constructive solver. Macros are permutations, NOT original-move words.
# Each macro preserves the points previously solved at its endpoint.
SgpDecFLResearch.SolvePoints := function(G, g, points)
  local H, r, killers, stages, x, t;
  if not g in G then Error("configuration outside G"); fi;
  H := G; r := g; killers := []; stages := [];
  for x in points do
    t := RepresentativeAction(H,x,x^r,OnPoints);
    if t = fail then Error("internal error: residual not in stabilizer"); fi;
    Add(killers,t^-1);
    r := r*t^-1;
    H := Stabilizer(H,x);
    Add(stages,rec(point:=x, residual:=r, stabilizer:=H));
  od;
  return rec(killers:=killers, stages:=stages, residual:=r, stabilizer:=H);
end;;
