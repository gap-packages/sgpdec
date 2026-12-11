# Shared reference helpers for the native dependency regression suites.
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
