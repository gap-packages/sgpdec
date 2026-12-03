gap> START_TEST("SgpDec package: lowerbound_progress.tst");
gap> LoadPackage("sgpdec", false);;
gap> IsBound(InfoEssentialDependency);
true
gap> IsBound(MaxChainOfEssentialDependencyWithProgress);
true
gap> SetInfoLevel(InfoEssentialDependency, 0);;
gap> edlb_T3 := FullTransformationSemigroup(3);;
gap> edlb_sk3 := Skeleton(edlb_T3);;
gap> edlb_p3 := MaxChainOfEssentialDependencyWithProgress(edlb_sk3, rec(certifiedUpper:=2));;
gap> [edlb_p3.lower,edlb_p3.upper,edlb_p3.exact,Length(edlb_p3.path),edlb_p3.tests];
[ 2, 2, true, 2, 1 ]
gap> MaxChainOfEssentialDependency(edlb_sk3);
Maximum Chain Found:{1,2,3} -> {1,2}
2
gap> edlb_T4 := FullTransformationSemigroup(4);;
gap> edlb_sk4 := Skeleton(edlb_T4);;
gap> edlb_p4 := MaxChainOfEssentialDependencyWithProgress(edlb_sk4, rec(certifiedUpper:=3));;
gap> [edlb_p4.lower,edlb_p4.upper,edlb_p4.exact,Length(edlb_p4.path)];
[ 3, 3, true, 3 ]
gap> SetInfoLevel(InfoEssentialDependency, 1);;
gap> InfoLevel(InfoEssentialDependency);
1
gap> SetInfoLevel(InfoEssentialDependency, 2);;
gap> InfoLevel(InfoEssentialDependency);
2
gap> SetInfoLevel(InfoEssentialDependency, 0);;
gap> STOP_TEST("SgpDec package: lowerbound_progress.tst", 10000);
