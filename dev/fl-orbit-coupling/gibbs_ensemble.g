# Experimental, local only. Read prototype.g and cube.g first.
# Right actions throughout; no change to SgpDec initialization.
SgpDecFLGibbs := rec();;
SgpDecFLGibbs.Model := function(kind)
  local C, m, i, j;
  C:=SgpDecFLCube;
  if kind="pocket" then
    m:=rec(kind:=kind, blocks:=[C.corners], moves:=List(C.moves,g->RestrictedPerm(g,[1..24])));
  elif kind="rubik" then
    m:=rec(kind:=kind,blocks:=[C.corners,C.edges],moves:=C.moves);
  else Error("unknown cube model"); fi;
  m.group:=Group(m.moves); m.names:=C.names;
  m.letters:=[]; m.faces:=[]; m.turns:=[];
  for i in [1..6] do
    for j in [1,2,-1] do
      Add(m.faces,i); Add(m.turns,m.moves[i]^j);
      Add(m.letters,Concatenation(m.names[i],["","2","'"][Position([1,2,-1],j)]));
    od;
  od;
  # One marker for each cubie except the last in each invariant orbit.
  m.markers:=Concatenation(List(m.blocks,b->List(b{[1..Length(b)-1]},x->x[1])));
  return m;
end;;

# Orient each block by transporting an ordering from a reference block.
# The remaining ambiguity is precisely a cyclic shift.
SgpDecFLGibbs.Orient := function(blocks,moves)
  local orders, q, head, i, g, image, j, k, d;
  orders:=[]; orders[1]:=ShallowCopy(blocks[1]); q:=[1]; head:=1;
  while head<=Length(q) do
    i:=q[head]; head:=head+1;
    for g in moves do
      image:=List(orders[i],x->x^g);
      j:=Position(List(blocks,Set),Set(image));
      Assert(0,j<>fail);
      if not IsBound(orders[j]) then orders[j]:=image; Add(q,j); fi;
      d:=Position(orders[j],image[1])-1;
      for k in [1..Length(image)] do
        Assert(0,image[k]=orders[j][((k-1+d) mod Length(image))+1]);
      od;
    od;
  od;
  Assert(0,Length(q)=Length(blocks)); return orders;
end;;

# Explicit wreath coordinates: sigma on blocks, orientation increment
# indexed by SOURCE block. Twist/flip sum is evaluated modulo r.
SgpDecFLGibbs.Coordinates := function(orders,g)
  local sigma,v,i,j,k,d,image,r;
  sigma:=[]; v:=[]; r:=Length(orders[1]);
  for i in [1..Length(orders)] do
    image:=List(orders[i],x->x^g);
    j:=Position(List(orders,Set),Set(image)); Assert(0,j<>fail);
    d:=Position(orders[j],image[1])-1;
    for k in [1..r] do Assert(0,image[k]=orders[j][((k-1+d) mod r)+1]); od;
    Add(sigma,j); Add(v,d);
  od;
  return rec(sigma:=PermList(sigma),v:=v);
end;;

SgpDecFLGibbs.Compose := function(a,b,r)
  return rec(sigma:=a.sigma*b.sigma,
             v:=List([1..Length(a.v)],i->(a.v[i]+b.v[i^a.sigma]) mod r));
end;;

# Realize one local coordinate transformation on a sticker label.
# This is the explicit two-level wreath action, not an independent move.
SgpDecFLGibbs.LocalAction := function(orders,coord,x)
  local i,a,r;
  i:=PositionProperty(orders,b->x in b);
  Assert(0,i<>fail);
  a:=Position(orders[i],x)-1; r:=Length(orders[i]);
  return orders[i^coord.sigma][((a+coord.v[i]) mod r)+1];
end;;

# Direct product of the orbit-specific coordinate transformations,
# restricted to the observed diagonal tuple. All use the same g.
SgpDecFLGibbs.WreathStep := function(m,state,g,orders)
  local E,coords,i,j,out;
  E:=SgpDecFLGibbs;
  coords:=List(orders,o->E.Coordinates(o,g)); out:=[];
  for i in [1..Length(state)] do
    j:=PositionProperty(orders,o->ForAny(o,b->state[i] in b));
    Assert(0,j<>fail);
    Add(out,E.LocalAction(orders[j],coords[j],state[i]));
  od;
  return out;
end;;

# Tuple of observed sticker positions. This is the diagonal action.
SgpDecFLGibbs.State := function(m,g)
  return List(m.markers,x->x^g);
end;;

SgpDecFLGibbs.Step := function(state,g)
  return List(state,x->x^g);
end;;

# Exact constructive baseline; corrections are permutations, not free moves.
SgpDecFLGibbs.Sequential := function(m,g)
  local H,res,x,t,macros,indices,solved;
  H:=m.group; res:=g; macros:=[]; indices:=[]; solved:=[];
  Assert(0,g in H);
  for x in m.markers do
    Add(indices,Length(Orbit(H,x)));
    t:=RepresentativeAction(H,x,x^res,OnPoints);
    Assert(0,t<>fail);
    t:=t^-1; res:=res*t; Add(macros,t);
    H:=Stabilizer(H,x); Add(solved,x);
    Assert(0,res in H and ForAll(solved,y->y^res=y));
  od;
  Assert(0,Size(H)=1 and IsOne(res));
  Assert(0,g*Product(macros,One(m.group))=res);
  return rec(macros:=macros,indices:=indices,residual:=res);
end;;

# Bounded pattern tables: one orbit only, at most 4 observed markers.
# Base-24 encoding reserves 24^k slots, only reachable tuples are visited.
# Each table has its own local goal. No global cube enumeration.
SgpDecFLGibbs.Key := function(state,offset)
  local k,x;
  k:=0; for x in state do k:=24*k+x-offset-1; od;
  return k+1;
end;;

SgpDecFLGibbs.PDB := function(m,ids)
  local E,offset,goal,dist,q,head,state,k,g,next,nk,maxd,started;
  E:=SgpDecFLGibbs; started:=Runtime();
  Assert(0,Length(ids)>=1 and Length(ids)<=4 and Length(Set(ids))=Length(ids));
  goal:=m.markers{ids}; offset:=24*QuoInt(goal[1]-1,24);
  Assert(0,ForAll(goal,x->x>offset and x<=offset+24));
  dist:=[]; k:=E.Key(goal,offset); dist[k]:=0; q:=[goal]; head:=1; maxd:=0;
  while head<=Length(q) do
    state:=q[head]; head:=head+1; k:=E.Key(state,offset);
    for g in m.turns do
      next:=E.Step(state,g); nk:=E.Key(next,offset);
      if not IsBound(dist[nk]) then
        dist[nk]:=dist[k]+1; maxd:=Maximum(maxd,dist[nk]); Add(q,next);
      fi;
    od;
  od;
  return rec(ids:=ids,offset:=offset,dist:=dist,count:=Length(q),
             diameter:=maxd,milliseconds:=Runtime()-started);
end;;

SgpDecFLGibbs.Distance := function(db,state)
  local k;
  k:=SgpDecFLGibbs.Key(state{db.ids},db.offset);
  Assert(0,IsBound(db.dist[k])); return db.dist[k];
end;;

SgpDecFLGibbs.Heuristic := function(model,dbs,state,mode)
  local E,localdist,corner,edge,h;
  E:=SgpDecFLGibbs;
  if mode="zero" then return 0; fi;
  localdist:=List(dbs.single,d->E.Distance(d,state));
  corner:=QuoInt(Sum(localdist{[1..7]})+3,4); edge:=0;
  if model.kind="rubik" then edge:=QuoInt(Sum(localdist{[8..18]})+3,4); fi;
  h:=Maximum(Concatenation(localdist,[corner,edge]));
  if mode="single" then return h; fi;
  if mode<>"blocks" then Error("unknown heuristic"); fi;
  return Maximum(Concatenation([h],List(dbs.blocks,d->E.Distance(d,state))));
end;;

SgpDecFLGibbs.Build := function(m)
  local E,parts,single,blocks,p,db;
  E:=SgpDecFLGibbs; parts:=[[1..3],[4..7]];
  if m.kind="rubik" then Append(parts,[[8..11],[12..15],[16..18]]); fi;
  single:=List([1..Length(m.markers)],i->E.PDB(m,[i]));
  blocks:=[];
  for p in parts do
    db:=E.PDB(m,p); Add(blocks,db);
    Print(m.kind," pattern ",p,": ",db.count," states; diameter ",db.diameter,
          "; ",db.milliseconds," ms\n");
  od;
  return rec(single:=single,blocks:=blocks);
end;;

# IDA* in face-turn metric (U,U2,U' each unit cost).
# Safe reductions: no consecutive same face; adjacent opposite faces
# commute, choose ascending face index. One common move for every marker.
# Exhaustion is explicit, never reported as a solution.
SgpDecFLGibbs.Search := function(m,dbs,g,mode,maxDepth,maxNodes)
  local E,start,goal,visit,limit,nodes,aborted,answer,path,i,next,started,status;
  E:=SgpDecFLGibbs; Assert(0,g in m.group);
  start:=E.State(m,g); goal:=m.markers; nodes:=0; aborted:=false;
  answer:=fail; path:=[]; started:=Runtime();
  visit:=function(state,depth,lastface)
    local h,j,f;
    if nodes>=maxNodes then aborted:=true; return false; fi;
    nodes:=nodes+1;
    h:=E.Heuristic(m,dbs,state,mode);
    if depth+h>limit then return false; fi;
    if state=goal then answer:=ShallowCopy(path); return true; fi;
    if depth=limit then return false; fi;
    for j in [1..Length(m.turns)] do
      f:=m.faces[j];
      if f<>lastface and not (lastface>0 and
          QuoInt(f-1,2)=QuoInt(lastface-1,2) and f<lastface) then
        Add(path,j);
        if visit(E.Step(state,m.turns[j]),depth+1,f) then return true; fi;
        Remove(path);
        if aborted then return false; fi;
      fi;
    od;
    return false;
  end;
  limit:=E.Heuristic(m,dbs,start,mode);
  while limit<=maxDepth do
    if visit(start,0,0) then break; fi;
    if aborted then break; fi;
    limit:=limit+1;
  od;
  status:="depth-limit";
  if aborted then status:="node-limit"; fi;
  if answer<>fail then
    Assert(0,IsOne(g*Product(m.turns{answer},One(m.group))));
    status:="solved";
    return rec(status:=status,word:=m.letters{answer},indices:=answer,
      length:=Length(answer),nodes:=nodes,milliseconds:=Runtime()-started);
  fi;
  return rec(status:=status,nodes:=nodes,milliseconds:=Runtime()-started);
end;;
