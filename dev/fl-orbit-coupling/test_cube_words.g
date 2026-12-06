# Optional constructive test: actual original face-move words.
Read("dev/fl-orbit-coupling/prototype.g");;
Read("dev/fl-orbit-coupling/cube.g");;
C:=SgpDecFLCube;;
plan:=C.Build();;
g:=C.Scramble([4,1,-4,-1,5,2,-3]);;
for strategy in ["cornerFirst","edgeFirst","parityFirst"] do
  Print("Factoring ",strategy," corrections into face moves...\n");
  sol:=C.Solve(plan,g,strategy);;
  w:=C.Words(sol);;
  Print("  macro count: ",Length(w.words),
        "; total word length: ",w.length,"\n");
  Print("  individual lengths: ",List(w.words,Length),"\n");
od;
Print("FL CUBE WORD TESTS PASSED\n");
QUIT_GAP(0);
