# Run from the SgpDec repository root in a fresh GAP process.
Read("generalized-dependencies/orbit-classes/tests/generators/genius_jumps.g");;
Read("generalized-dependencies/orbit-classes/tests/generators/genius_jump_n1.g");;
GJTestData := GeniusJump(1);;
GJAssert(GJTestData.degree=55,"unexpected degree for n=1");
GJAssert(Length(GJCheckDependencies(GJTestData))=2,"wrong witness count for n=1");
GJTestSizes := GJCheckEnumeration(GJTestData);;
GJAssert(GJTestSizes.SSize=795 and GJTestSizes.MSize=759,"wrong n=1 sizes");
GJAssert(AsSet(GJTestData.S)=AsSet(Monoid(S1gens)),"n=1 S differs from fixture");
GJAssert(AsSet(GJTestData.M)=AsSet(Monoid(M1gens)),"n=1 M differs from fixture");
GJTestData2 := GeniusJumpData(2);;
GJAssert(GJTestData2.degree=217,"unexpected degree for n=2");
GJAssert(Length(GJCheckDependencies(GJTestData2))=4,"wrong witness count for n=2");
Print("GENIUS JUMPS GENERATOR REGRESSIONS PASSED\n");
QUIT_GAP(0);
