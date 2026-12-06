# Fixed-center 3x3x3 cube, 48 non-center stickers.
# Coordinates: x right, y up, z front; each turn clockwise as seen from outside.
# Blocks list all stickers on one physical cubie. Labels generated from integer
# position/normal pairs under a rigid quarter rotation of the selected face.
SgpDecFLCube := rec();;
SgpDecFLCube.names := ["U","D","L","R","F","B"];;
SgpDecFLCube.moves := [
  (7,19,22,10)(8,21,23,12)(9,20,24,11)(31,37,47,39)(32,38,48,40),
  (1,4,16,13)(2,6,17,15)(3,5,18,14)(25,35,41,33)(26,36,42,34),
  (1,9,10,6)(2,8,11,5)(3,7,12,4)(25,28,31,30)(26,27,32,29),
  (13,18,22,21)(14,17,23,20)(15,16,24,19)(41,46,47,44)(42,45,48,43),
  (4,11,22,17)(5,10,23,16)(6,12,24,18)(29,39,45,35)(30,40,46,36),
  (1,14,19,8)(2,13,20,7)(3,15,21,9)(27,33,43,37)(28,34,44,38)
];;
SgpDecFLCube.corners := [[1, 2, 3], [4, 5, 6], [7, 8, 9], [10, 11, 12], [13, 14, 15], [16, 17, 18], [19, 20, 21], [22, 23, 24]];;
SgpDecFLCube.edges := [[25, 26], [27, 28], [29, 30], [31, 32], [33, 34], [35, 36], [37, 38], [39, 40], [41, 42], [43, 44], [45, 46], [47, 48]];;
SgpDecFLCube.group := Group(SgpDecFLCube.moves);;

# Build a chain using setwise stabilizers of cubie blocks, followed by
# point stabilizers of marked stickers. Coordinates are transversal indices.
SgpDecFLCube.Phase := function(G, blocks)
  local H, chain, indices, levels, stages, b, M, P, ip, io;
  H := G; chain := [G]; indices := []; levels := []; stages := [];
  for b in blocks do
    b := Set(b);
    M := Stabilizer(H,b,OnSets);
    P := Stabilizer(M,b[1],OnPoints);
    # A sticker uniquely determines its cubie block in this action.
    Assert(0, P=Stabilizer(H,b[1],OnPoints));
    ip := Index(H,M); io := Index(M,P);
    Add(indices,[ip,io]);
    if ip>1 then
      Add(chain,M); Add(levels,rec(kind:="position",block:=b));
    fi;
    if io>1 then
      Add(chain,P); Add(levels,rec(kind:="orientation",block:=b));
    fi;
    Add(stages,rec(block:=b,lastLevel:=Length(levels),bottom:=P));
    H := P;
  od;
  return rec(top:=G,bottom:=H,blocks:=blocks,indices:=indices,
             levels:=levels,stages:=stages,
             system:=SgpDecFLResearch.System(chain));
end;;

SgpDecFLCube.SolvePhase := function(phase,g)
  local R, s, r, i, j, t, killers, solved, stage;
  R := SgpDecFLResearch;
  s := R.Sift(phase.system,g);
  r := g; j := 0; killers := []; solved := [];
  Assert(0,s.residual*R.Decode(phase.system,s.coords)=g);
  for stage in phase.stages do
    while j<stage.lastLevel do
      j := j+1;
      t := R.Rep(phase.system,j,s.coords[j])^-1;
      r := r*t; Add(killers,t);
      Assert(0, r in phase.system.chain[j+1]);
    od;
    Append(solved,stage.block);
    Assert(0, ForAll(solved,i->i^r=i));
    Assert(0,r in stage.bottom);
  od;
  Assert(0,r=s.residual);
  return rec(coords:=s.coords,killers:=killers,residual:=r);
end;;

SgpDecFLCube.Restrict := function(g,points)
  local images,i;
  images := [1..48];
  for i in points do images[i]:=i^g; od;
  return PermList(images);
end;;

# Build separate reusable coordinate systems for the two sequential orders
# and for the parity-even kernels.
SgpDecFLCube.Build := function()
  local C, G, A, B, c, cp, ep, ec, ce, pc, pe, a, b;
  C := SgpDecFLCube; G := C.group;
  A := Concatenation(C.corners); B := Concatenation(C.edges);
  c := SgpDecFLResearch.Coupling(G,A,B);
  Assert(0,Size(G)=43252003274489856000);
  Assert(0,Size(Image(c.actionA))=88179840);
  Assert(0,Size(Image(c.actionB))=980995276800);
  Assert(0,c.quotientSize=2 and Size(c.jointKernel)=1);
  Assert(0,Size(c.kernelA)=490497638400);
  Assert(0,Size(c.kernelB)=44089920);
  # Parity is on cubie positions, NOT on the 24 edge stickers.
  a := ActionHomomorphism(G,List(C.corners,Set),OnSets);
  b := ActionHomomorphism(G,List(C.edges,Set),OnSets);
  Assert(0,ForAll(C.moves,g->SignPerm(Image(a,g))=-1
                            and SignPerm(Image(b,g))=-1));
  Assert(0,ForAll(GeneratorsOfGroup(c.productKernel),
    g->SignPerm(Image(a,g))=1 and SignPerm(Image(b,g))=1));
  cp := C.Phase(G,C.corners);
  ep := C.Phase(G,C.edges);
  Assert(0,cp.bottom=c.kernelA and ep.bottom=c.kernelB);
  ce := C.Phase(cp.bottom,C.edges);
  ec := C.Phase(ep.bottom,C.corners);
  pc := C.Phase(c.kernelB,C.corners);
  pe := C.Phase(c.kernelA,C.edges);
  Assert(0,ForAll([ce,ec,pc,pe],p->Size(p.bottom)=1));
  return rec(coupling:=c,cornerAction:=a,edgeAction:=b,
    cornerFirst:=[cp,ce],edgeFirst:=[ep,ec],parityFirst:=[pc,pe]);
end;;

SgpDecFLCube.Solve := function(plan,g,strategy)
  local C,r,p,k,parts,parity,isolated;
  C:=SgpDecFLCube;
  if not g in C.group then Error("not a legal cube configuration"); fi;
  r:=g; k:=[]; parts:=[]; parity:=[];
  if strategy="parityFirst" then
    if not r in plan.coupling.productKernel then
      parity:=[C.moves[1]^-1]; Append(k,parity); r:=r*parity[1];
    fi;
    Assert(0,r in plan.coupling.productKernel);
    isolated:=C.Restrict(r,Concatenation(C.corners));
    Assert(0,isolated in plan.coupling.kernelB);
    p:=C.SolvePhase(plan.parityFirst[1],isolated);
    Add(parts,p); Append(k,p.killers);
    r:=r*Product(p.killers,One(C.group));
    Assert(0,r in plan.coupling.kernelA);
    p:=C.SolvePhase(plan.parityFirst[2],r);
    Add(parts,p); Append(k,p.killers); r:=p.residual;
  elif strategy="cornerFirst" or strategy="edgeFirst" then
    for isolated in plan.(strategy) do
      p:=C.SolvePhase(isolated,r);
      Add(parts,p); Append(k,p.killers); r:=p.residual;
    od;
  else Error("unknown strategy"); fi;
  Assert(0,IsOne(r));
  Assert(0,g*Product(k,One(C.group))=r);
  return rec(strategy:=strategy,parts:=parts,parity:=parity,
             killers:=k,residual:=r);
end;;

# Signed face indices 1..6 and -1..-6: positive clockwise.
SgpDecFLCube.Scramble := function(w)
  local C;
  C:=SgpDecFLCube;
  return Product(List(w,i->C.moves[AbsInt(i)]^SignInt(i)),One(C.group));
end;;

# Construct words in the six original face moves, separately for each FL
# correction. GAP's factorization is constructive, not a short-word guarantee.
SgpDecFLCube.Words := function(solution)
  local C, hom, words, t, w, total;
  C:=SgpDecFLCube;
  Assert(0,GeneratorsOfGroup(C.group)=C.moves);
  hom:=EpimorphismFromFreeGroup(C.group : names:=C.names);
  words:=[]; total:=0;
  for t in solution.killers do
    if IsOne(t) then
      w:=One(Source(hom));
    else
      w:=PreImagesRepresentative(hom,t);
    fi;
    Assert(0,w<>fail and Image(hom,w)=t);
    total:=total+Length(w); Add(words,w);
  od;
  return rec(words:=words,length:=total);
end;;
