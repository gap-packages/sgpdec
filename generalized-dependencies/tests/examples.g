# Shared small examples for dependency tests and comparisons.
GDExample26 := function(relabel)
  local g,p;
  g := List([[1,2,3,4,5],[3,4,1,2,5],[1,2,1,2,5],
             [2,1,2,1,5],[2,5,2,5,1],[1,2,2,1,5]],Transformation);
  if relabel then
    p := (1,5);
    g := List(g,t->Transformation(List([1..5],i->((i^p)^t)^p)));
  fi;
  return Semigroup(g);
end;
GDProduct := function(n,m,fullSecond)
  local a,b,g;
  a := GeneratorsOfSemigroup(FullTransformationSemigroup(n));
  g := List(a,t->Transformation(Concatenation(List([1..n],i->i^t),[n+1..n+m])));
  if fullSecond then
    b := GeneratorsOfSemigroup(FullTransformationSemigroup(m));
    Append(g,List(b,t->Transformation(Concatenation([1..n],List([1..m],i->n+i^t)))));
  else
    if m<>2 then Error("C2 factor requires m=2"); fi;
    Add(g,Transformation(Concatenation([1..n],[n+2,n+1])));
  fi;
  return Semigroup(g);
end;
# Explicit enumeration is for SMALL towers, not a scalable constructor.
GDBurningTower := function(n)
  local ts;
  if n<3 or n>6 then Error("explicit tower constructor restricted to 3<=n<=6"); fi;
  ts := Filtered(Tuples([1..n],n),t->
    ForAll([1..Maximum(0,Length(Set(t))-3)],i->t[i]=i));
  return Semigroup(List(ts,Transformation));
end;
