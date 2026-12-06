Read("dev/fl-orbit-coupling/prototype.g");;
Read("dev/fl-orbit-coupling/cube.g");;
Read("dev/fl-orbit-coupling/cube_word_transversals.g");;
C:=SgpDecFLCube;; W:=SgpDecFLCubeWord;;
plan:=C.Build();;
opt:=W.Build(plan);;
# Same seven-turn scramble as test_cube_words.g, plus the earlier examples.
scrambles:=[[],[1],[1,2],[4,1,-4,-1],[4,1,-4,-1,5,2,-3],
            [1,4,-5,2,3,-6,1,4,5,-1,2,-3,6,4,-2]];;
for seq in scrambles do
  g:=C.Scramble(seq);;
  Print("Scramble: ",seq,"\n");
  for strategy in ["cornerFirst","edgeFirst","parityFirst"] do
    sol:=W.Solve(opt,g,strategy);;
    Assert(0,IsOne(sol.residual));
    Print("  ",strategy,": ",sol.length," letters before concatenation, ",
          sol.reducedLength," after free reduction; parity turn ",
          sol.parityTurn,"\n");
    if Length(seq)=7 then
      baseline:=C.Words(C.Solve(plan,g,strategy));;
      Print("    original representatives: ",baseline.length,
            "; word-aware: ",sol.reducedLength,"\n");
    fi;
  od;
od;
Print("FL WORD-AWARE TRANSVERSAL TESTS PASSED\n");
QUIT_GAP(0);
