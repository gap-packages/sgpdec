# Word-aware FL transversal representatives for the cube experiment.
# Read prototype.g and cube.g before this file.
SgpDecFLCubeWord := rec();;

SgpDecFLCubeWord.Entry := function(p,w)
  return rec(perm:=p,word:=w,cost:=Length(w));
end;;

SgpDecFLCubeWord.Dedup := function(entries)
  local out,e;
  entries:=Filtered(entries,e->not IsOne(e.perm));
  Sort(entries,function(a,b)
    if a.perm=b.perm then return a.cost<b.cost; fi;
    return a.perm<b.perm;
  end);
  out:=[];
  for e in entries do
    if IsEmpty(out) or Last(out).perm<>e.perm then Add(out,e); fi;
  od;
  return out;
end;;

# If two words give the same action on an invariant set, their quotient
# fixes that set pointwise. Use a cheapest representative per observed action.
SgpDecFLCubeWord.Collisions := function(entries,points)
  local W, keyed,out,e,anchor;
  W:=SgpDecFLCubeWord;
  keyed:=List(entries,e->rec(entry:=e,key:=List(points,x->x^e.perm)));
  Sort(keyed,function(a,b)
    if a.key=b.key then return a.entry.cost<b.entry.cost; fi;
    return a.key<b.key;
  end);
  out:=[]; anchor:=fail;
  for e in keyed do
    if anchor=fail or anchor.key<>e.key then
      anchor:=e;
    else
      Add(out,W.Entry(e.entry.perm*anchor.entry.perm^-1,
                      e.entry.word*anchor.entry.word^-1));
      Add(out,W.Entry(anchor.entry.perm*e.entry.perm^-1,
                      anchor.entry.word*e.entry.word^-1));
    fi;
  od;
  return W.Dedup(out);
end;;

SgpDecFLCubeWord.Library := function()
  local W,C,hom,fg,atoms,entries,a,b,c,p,w,base,pureA,pureB,i,j;
  W:=SgpDecFLCubeWord; C:=SgpDecFLCube;
  Assert(0,GeneratorsOfGroup(C.group)=C.moves);
  hom:=EpimorphismFromFreeGroup(C.group : names:=C.names);
  fg:=GeneratorsOfGroup(Source(hom));
  atoms:=[];
  for i in [1..6] do
    for j in [1,-1,2] do
      Add(atoms,W.Entry(C.moves[i]^j,fg[i]^j));
    od;
  od;
  entries:=ShallowCopy(atoms);
  for a in atoms do
    for b in atoms do
      p:=a.perm*b.perm*a.perm^-1*b.perm^-1;
      if not IsOne(p) then
        w:=a.word*b.word*a.word^-1*b.word^-1;
        Add(entries,W.Entry(p,w));
        for c in atoms do
          Add(entries,W.Entry(c.perm*p*c.perm^-1,c.word*w*c.word^-1));
        od;
      fi;
    od;
  od;
  base:=W.Dedup(entries);
  pureA:=W.Collisions(base,Concatenation(C.corners));
  pureB:=W.Collisions(base,Concatenation(C.edges));
  entries:=W.Dedup(Concatenation(base,pureA,pureB));
  Assert(0,ForAll(entries,e->Image(hom,e.word)=e.perm));
  Print("Short macro library: ",Length(entries)," permutations; ",
        Length(pureA)," corner-fixing and ",Length(pureB),
        " edge-fixing collision macros before deduplication.\n");
  return rec(hom:=hom,entries:=entries);
end;;

# Shortest paths in a small sticker orbit, with edge weights given by word
# length. The nominal path cost ignores cancellation across consecutive edges.
SgpDecFLCubeWord.Paths := function(states,x,entries,hom)
  local d,done,reps,words,start,i,best,e,j,cost;
  d:=List(states,y->fail); done:=List(states,y->false);
  reps:=List(states,y->fail); words:=List(states,y->fail);
  start:=Position(states,x);
  d[start]:=0; reps[start]:=One(Range(hom)); words[start]:=One(Source(hom));
  while true do
    best:=fail;
    for i in [1..Length(states)] do
      if not done[i] and d[i]<>fail and
         (best=fail or d[i]<d[best]) then best:=i; fi;
    od;
    if best=fail then break; fi;
    done[best]:=true;
    for e in entries do
      j:=Position(states,states[best]^e.perm);
      Assert(0,j<>fail);
      cost:=d[best]+e.cost;
      if d[j]=fail or cost<d[j] then
        d[j]:=cost; reps[j]:=reps[best]*e.perm;
        words[j]:=words[best]*e.word;
      fi;
    od;
  od;
  return rec(distance:=d,reps:=reps,words:=words);
end;;

# Cover the entire exact point orbit. A short library need not generate
# the whole residual group. Missing orbit states are connected constructively.
SgpDecFLCubeWord.OrbitWords := function(H,b,library)
  local W,x,states,entries,paths,covered,fallback,i,t,w,e;
  W:=SgpDecFLCubeWord; x:=b[1];
  states:=Set(Orbit(H,x));
  if Length(states)=1 then
    paths:=W.Paths(states,x,[],library.hom);
    return rec(states:=states,paths:=paths,covered:=1,fallback:=0);
  fi;
  entries:=Filtered(library.entries,e->e.perm in H);
  paths:=W.Paths(states,x,entries,library.hom);
  covered:=Number(paths.distance,d->d<>fail); fallback:=0;
  while fail in paths.distance do
    i:=Position(paths.distance,fail);
    t:=RepresentativeAction(H,x,states[i],OnPoints);
    Assert(0,t<>fail);
    w:=PreImagesRepresentative(library.hom,t);
    Assert(0,w<>fail and Image(library.hom,w)=t);
    Add(entries,W.Entry(t,w)); Add(entries,W.Entry(t^-1,w^-1));
    fallback:=fallback+1;
    paths:=W.Paths(states,x,entries,library.hom);
  od;
  for i in [1..Length(states)] do
    Assert(0,x^paths.reps[i]=states[i]);
    Assert(0,Image(library.hom,paths.words[i])=paths.reps[i]);
  od;
  return rec(states:=states,paths:=paths,covered:=covered,fallback:=fallback);
end;;

# Project sticker representatives to position cosets or select those
# in the home cubie for orientation cosets.
SgpDecFLCubeWord.Table := function(tr,b,orbit,orientation)
  local W,tab,i,j,p,w,e;
  W:=SgpDecFLCubeWord;
  tab:=List([1..Length(tr)],i->fail);
  for i in [1..Length(orbit.states)] do
    if not orientation or orbit.states[i] in b then
      p:=orbit.paths.reps[i]; w:=orbit.paths.words[i];
      j:=PositionCanonical(tr,p);
      Assert(0,j<>fail);
      e:=W.Entry(p,w);
      if tab[j]=fail or e.cost<tab[j].cost then tab[j]:=e; fi;
    fi;
  od;
  Assert(0,not fail in tab);
  return tab;
end;;

SgpDecFLCubeWord.Phase := function(phase,library)
  local W,top,stage,i,j,orbit,tab,tables,coverage,fallback,slots;
  W:=SgpDecFLCubeWord; top:=phase.top;
  tables:=[]; coverage:=[]; fallback:=0; j:=0;
  for stage in phase.stages do
    orbit:=W.OrbitWords(top,stage.block,library);
    Add(coverage,[orbit.covered,Length(orbit.states)]);
    fallback:=fallback+orbit.fallback;
    while j<stage.lastLevel do
      j:=j+1;
      tab:=W.Table(phase.system.transversals[j],stage.block,orbit,
                   phase.levels[j].kind="orientation");
      for i in [1..Length(tab)] do
        Assert(0,tab[i].perm in phase.system.chain[j]);
        Assert(0,PositionCanonical(phase.system.transversals[j],tab[i].perm)=i);
      od;
      Add(tables,tab);
    od;
    top:=stage.bottom;
  od;
  slots:=Sum(tables,Length);
  return rec(base:=phase,tables:=tables,coverage:=coverage,
             fallback:=fallback,slots:=slots);
end;;

SgpDecFLCubeWord.Build := function(plan)
  local W,library,result,strategy,p;
  W:=SgpDecFLCubeWord; library:=W.Library();
  result:=rec(base:=plan,hom:=library.hom);
  for strategy in ["cornerFirst","edgeFirst","parityFirst"] do
    Print("Building word-aware ",strategy," transversals...\n");
    result.(strategy):=List(plan.(strategy),p->W.Phase(p,library));
    for p in result.(strategy) do
      Print("  sticker orbit coverage: ",p.coverage,
            "; fallbacks: ",p.fallback,
            "; stored transversal representatives: ",p.slots,"\n");
    od;
  od;
  return result;
end;;

# Changing representatives changes the later coordinates. Sift anew.
SgpDecFLCubeWord.SolvePhase := function(opt,g)
  local phase,r,coords,killers,words,j,s,solved,i,k,e;
  phase:=opt.base; r:=g;
  coords:=[]; killers:=[]; words:=[]; solved:=[]; j:=0;
  Assert(0,g in phase.top);
  for s in phase.stages do
    while j<s.lastLevel do
      j:=j+1;
      k:=PositionCanonical(phase.system.transversals[j],r);
      e:=opt.tables[j][k];
      Add(coords,k); Add(killers,e.perm^-1); Add(words,e.word^-1);
      r:=r*e.perm^-1;
      Assert(0,r in phase.system.chain[j+1]);
    od;
    Append(solved,s.block);
    Assert(0,ForAll(solved,i->i^r=i) and r in s.bottom);
  od;
  Assert(0,r=g*Product(killers,One(phase.top)));
  return rec(coords:=coords,killers:=killers,words:=words,residual:=r);
end;;

# For parity-first, optionally compare all 12 quarter-turn parity corrections.
SgpDecFLCubeWord.SolveWithParity := function(opt,g,strategy,turn)
  local W,C,plan,r,k,words,parts,f,p,isolated,z,fullword;
  W:=SgpDecFLCubeWord; C:=SgpDecFLCube; plan:=opt.base;
  r:=g; k:=[]; words:=[]; parts:=[];
  if strategy="parityFirst" then
    if turn<>0 then
      f:=C.moves[AbsInt(turn)]^SignInt(turn);
      Add(k,f);
      Add(words,GeneratorsOfGroup(Source(opt.hom))[AbsInt(turn)]^SignInt(turn));
      r:=r*f;
    fi;
    Assert(0,r in plan.coupling.productKernel);
    isolated:=C.Restrict(r,Concatenation(C.corners));
    Assert(0,isolated in plan.coupling.kernelB);
    p:=W.SolvePhase(opt.parityFirst[1],isolated);
    Add(parts,p); Append(k,p.killers); Append(words,p.words);
    r:=r*Product(p.killers,One(C.group));
    Assert(0,r in plan.coupling.kernelA);
    p:=W.SolvePhase(opt.parityFirst[2],r);
    Add(parts,p); Append(k,p.killers); Append(words,p.words); r:=p.residual;
  elif strategy="cornerFirst" or strategy="edgeFirst" then
    for z in opt.(strategy) do
      p:=W.SolvePhase(z,r);
      Add(parts,p); Append(k,p.killers); Append(words,p.words); r:=p.residual;
    od;
  else Error("unknown strategy"); fi;
  Assert(0,IsOne(r) and g*Product(k,One(C.group))=r);
  Assert(0,ForAll([1..Length(k)],i->Image(opt.hom,words[i])=k[i]));
  fullword:=Product(words,One(Source(opt.hom)));
  Assert(0,g*Image(opt.hom,fullword)=One(C.group));
  return rec(strategy:=strategy,parts:=parts,killers:=k,words:=words,
             residual:=r,parityTurn:=turn,
             length:=Sum(words,Length),reducedLength:=Length(fullword),
             word:=fullword);
end;;

SgpDecFLCubeWord.Solve := function(opt,g,strategy)
  local W,C,best,s,j;
  W:=SgpDecFLCubeWord; C:=SgpDecFLCube;
  Assert(0,g in C.group);
  if strategy<>"parityFirst" or g in opt.base.coupling.productKernel then
    return W.SolveWithParity(opt,g,strategy,0);
  fi;
  best:=fail;
  for j in Concatenation([1..6],[-6..-1]) do
    s:=W.SolveWithParity(opt,g,strategy,j);
    if best=fail or s.reducedLength<best.reducedLength then best:=s; fi;
  od;
  return best;
end;;
