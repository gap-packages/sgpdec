Read("dev/fl-orbit-coupling/prototype.g");;
Read("dev/fl-orbit-coupling/cube.g");;
C:=SgpDecFLCube;; R:=SgpDecFLResearch;;
Print("Constructing cube coordinate systems...\n");
plan:=C.Build();;
Print("Cube order: ",Size(C.group),"\n");
Print("Common quotient order: ",plan.coupling.quotientSize,"\n");
Assert(0,plan.cornerFirst[1].indices=
  [[8,3],[7,3],[6,3],[5,3],[4,3],[3,3],[2,3],[1,1]]);
Assert(0,plan.cornerFirst[2].indices=
  [[12,2],[11,2],[10,2],[9,2],[8,2],[7,2],[6,2],
   [5,2],[4,2],[3,2],[1,2],[1,1]]);
Assert(0,plan.edgeFirst[1].indices=
  [[12,2],[11,2],[10,2],[9,2],[8,2],[7,2],[6,2],
   [5,2],[4,2],[3,2],[2,2],[1,1]]);
Assert(0,plan.edgeFirst[2].indices=
  [[8,3],[7,3],[6,3],[5,3],[4,3],[3,3],[1,3],[1,1]]);
Assert(0,plan.parityFirst[1].indices=plan.edgeFirst[2].indices);
Assert(0,plan.parityFirst[2].indices=plan.cornerFirst[2].indices);

for strategy in ["cornerFirst","edgeFirst","parityFirst"] do
  Print(strategy,":\n");
  for phase in plan.(strategy) do
    Print("  position/orientation indices: ",phase.indices,"\n");
    Print("  coordinate count: ",phase.system.cardinality,
          "; residual order: ",Size(phase.bottom),"\n");
    Assert(0,ForAll(phase.indices,p->p[1]<=12 and p[2]<=3));
  od;
od;
# Two compact, 24-state exact point-orbit systems with physical levels.
for block in [C.corners[1],C.edges[1]] do
  phase:=C.Phase(C.group,[block]);;
  Assert(0,phase.system.cardinality=24);
  Assert(0,phase.bottom=Stabilizer(C.group,block[1]));
  for y in Orbit(C.group,block[1]) do
    lifts:=R.Lifts(phase.system,block[1],y);;
    Assert(0,lifts.count=1);
    coord:=lifts.at(1);;
    Assert(0,block[1]^R.Decode(phase.system,coord)=y);
    for a in C.moves do
      Assert(0, R.ActionAt(phase.system,coord,a)=
        R.Lifts(phase.system,block[1],y^a).at(1));
    od;
  od;
  Print("Exact 24-state point orbit: ",phase.indices,"\n");
od;
# Both parity values, a commutator, and a fixed longer scramble.
scrambles:=[[],[1],[1,2],[4,1,-4,-1],
            [1,4,-5,2,3,-6,1,4,5,-1,2,-3,6,4,-2]];
for seq in scrambles do
  g:=C.Scramble(seq);;
  for phase in [plan.cornerFirst[1],plan.edgeFirst[1]] do
    coords:=R.Sift(phase.system,g).coords;;
    for a in C.moves do
      Assert(0,R.ActionAt(phase.system,coords,a)=
        R.Sift(phase.system,g*a).coords);
    od;
  od;
  Print("Scramble: ",seq,"; parity: ",
        SignPerm(Image(plan.cornerAction,g)),"\n");
  for strategy in ["cornerFirst","edgeFirst","parityFirst"] do
    sol:=C.Solve(plan,g,strategy);;
    Assert(0,IsOne(sol.residual));
    Print("  ",strategy,": ",
      Number(sol.killers,k->not IsOne(k))," nonidentity FL corrections; ",
      List(sol.parts,p->p.coords),"\n");
  od;
od;
Print("FL CUBE REGRESSION TESTS PASSED\n");
QUIT_GAP(0);
