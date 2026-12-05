# Run from the SgpDec repository root; this test is intentionally standalone.
Read("dev/fl-orbit-coupling/prototype.g");;
R := SgpDecFLResearch;;
G := SymmetricGroup(4);; S := Stabilizer(G,1);;
H := Group((2,3));;
sys := R.System([G,S,H]);;
Assert(0, sys.cardinality = 12);
Assert(0, Last(R.OrbitChain(G,1)) = S);
for x in [1..4] do
  lifts := R.Lifts(sys,1,x);;
  Assert(0, lifts.count = 3);
  coords := List([1..lifts.count],lifts.at);;
  Assert(0, Length(Set(coords)) = 3);
  Assert(0, ForAll(coords,c -> 1^R.Decode(sys,c)=x));
od;
for g in G do
  s := R.Sift(sys,g);;
  Assert(0, s.residual in H);
  Assert(0, s.residual*R.Decode(sys,s.coords)=g);
  for a in GeneratorsOfGroup(G) do
    Assert(0, R.ActionAt(sys,s.coords,a)=R.Sift(sys,g*a).coords);
  od;
od;
# Adjacent factors linked by sign, order 18.
G := Group((1,2,3),(4,5,6),(1,2)(4,5));;
C := R.Coupling(G,[1..3],[4..6]);;
Assert(0, Size(G)=18 and C.quotientSize=2);
Assert(0, Size(C.kernelA)=3 and Size(C.kernelB)=3 and Size(C.jointKernel)=1);
for g in G do
  s := R.SolvePoints(G,g,[1..6]);;
  Assert(0, IsOne(s.residual));
  Assert(0, g*Product(s.killers,One(G))=s.residual);
  Assert(0, ForAll(s.stages,st -> st.residual in st.stabilizer));
od;
s := R.SolvePoints(G,(1,2)(4,5),[1..3]);;
Assert(0, s.residual in C.kernelA);
Assert(0, s.stabilizer=C.kernelA);
# Pairwise independent, jointly constrained.
G := Group((1,2)(3,4),(1,2)(5,6));;
for pair in [[[1,2],[3,4]],[[1,2],[5,6]],[[3,4],[5,6]]] do
  Assert(0, R.Coupling(G,pair[1],pair[2]).quotientSize=1);
od;
Assert(0, R.Coupling(G,[1..4],[5,6]).quotientSize=2);
# Independent and diagonal actions, sparse points.
Assert(0, R.Coupling(Group((2,4),(6,8)),[2,4],[6,8]).quotientSize=1);
Assert(0, R.Coupling(Group((2,4)(6,8)),[2,4],[6,8]).quotientSize=2);
G := Group((2,4,6));;
sys := R.System(R.OrbitChain(G,2));;
Assert(0, sys.cardinality=3);
Assert(0, R.Lifts(sys,2,6).count=1);
Assert(0, 2^R.Decode(sys,R.Lifts(sys,2,6).at(1))=6);
Assert(0, R.Lifts(sys,2,9)=fail);
sys := R.System([G]);;
Assert(0, R.Lifts(sys,1,1).at(1)=[]);
Print("FL ORBIT RESEARCH PROTOTYPE TESTS PASSED\n");
QUIT_GAP(0);
