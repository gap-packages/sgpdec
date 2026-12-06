Read("dev/fl-orbit-coupling/prototype.g");;
Read("dev/fl-orbit-coupling/cube.g");;
Read("dev/fl-orbit-coupling/gibbs_ensemble.g");;
(function()
local E,kind,m,b,o,r,g,a,h,oc,oe,orders,s,dbs,seq,sol1,sol2;
E:=SgpDecFLGibbs;
for kind in ["pocket","rubik"] do
  m:=E.Model(kind);;
  if kind="pocket" then
    Assert(0,Size(m.group)=88179840);
  else
    Assert(0,Size(m.group)=43252003274489856000);
  fi;
  orders:=List(m.blocks,b->E.Orient(b,m.moves));;
  for b in m.blocks do
    o:=E.Orient(b,m.moves);; r:=Length(b[1]);;
    for g in m.moves do
      a:=E.Coordinates(o,g);;
      Assert(0,Sum(a.v) mod r=0);
      for h in m.moves do
        Assert(0,E.Compose(a,E.Coordinates(o,h),r)=E.Coordinates(o,g*h));
      od;
    od;
  od;
  if kind="rubik" then
    oc:=E.Orient(m.blocks[1],m.moves);; oe:=E.Orient(m.blocks[2],m.moves);;
    Assert(0,ForAll(m.moves,g->SignPerm(E.Coordinates(oc,g).sigma)=
                                SignPerm(E.Coordinates(oe,g).sigma)));
  fi;
  s:=E.Sequential(m,One(m.group));;
  Assert(0,Product(s.indices)=Size(m.group));
  Print(kind," order ",Size(m.group),"; stabilizer indices ",s.indices,"\n");
  # Exhibit incompatibility of individually reachable local targets:
  # two distinct cubies cannot occupy the same cubie position.
  Assert(0,m.markers[2] in Orbit(m.group,m.markers[1]));
  Assert(0,RepresentativeAction(m.group,m.markers{[1,2]},
                          [m.markers[2],m.blocks[1][2][2]],OnTuples)=fail);
  dbs:=E.Build(m);;
  Assert(0,ForAll(dbs.single,d->d.count=24));
  Assert(0,List(dbs.blocks{[1,2]},d->d.count)=[9072,136080]);
  if kind="rubik" then
    Assert(0,List(dbs.blocks{[3,4,5]},d->d.count)=[190080,190080,10560]);
  fi;
  # Signed sequences: positive quarter turn, negative inverse.
  # Identical fixtures for the projected pocket and full cube.
  for seq in [[],[1],[1,2],[4,1,-4,-1],[4,1,-4,-1,5,2,-3],
              [1,4,-5,2,3,-6,1,4]] do
    g:=Product(List(seq,i->m.moves[AbsInt(i)]^SignInt(i)),One(m.group));;
    s:=E.Sequential(m,g);;
    Assert(0,IsOne(s.residual));
    for h in m.moves do
      Assert(0,E.WreathStep(m,E.State(m,g),h,orders)=E.State(m,g*h));
      Assert(0,E.Step(E.State(m,g),h)=E.State(m,g*h));
    od;
    # All known inverse-scramble lengths are upper bounds in face-turn metric.
    Print(kind," scramble ",seq,"; nonidentity stabilizer macros ",
          Number(s.macros,t->not IsOne(t)),"\n");
    sol1:=E.Search(m,dbs,g,"single",Length(seq),2000000);;
    sol2:=E.Search(m,dbs,g,"blocks",Length(seq),2000000);;
    Print("  singleton: ",sol1,"\n  blocks: ",sol2,"\n");
    Assert(0,sol2.status="solved" and sol2.length<=Length(seq));
    if sol1.status="solved" then Assert(0,sol1.length=sol2.length); fi;
  od;
  # Budget handling must be explicit.
  Assert(0,E.Search(m,dbs,m.moves[1],"blocks",0,100).status="depth-limit");
  Assert(0,E.Search(m,dbs,m.moves[1],"blocks",1,0).status="node-limit");
od;
Print("GIBBS ENSEMBLE TESTS PASSED\n");
end)();
QUIT_GAP(0);
