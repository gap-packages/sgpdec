gap> START_TEST("SgpDec: documented utilities");
gap> LoadPackage("sgpdec", false);;
gap> duS:=FullTransformationSemigroup(3);;
gap> duSk:=Skeleton(duS);;
gap> ForAll([1..3], k -> not IsEmpty(AllHolonomyCoords(k,duSk)) and
>     ForAll(AllHolonomyCoords(k,duSk), c -> AsHolonomyPoint(c,duSk)=k));
true
gap> duH:=HolonomyCascadeSemigroup(duSk);;
gap> DisplayStringHolonomyComponents(duSk)=DisplayString(duH);
true
gap> duMap:=HomomorphismTransformationSemigroup(duH);;
gap> AsSet(Range(duMap))=AsSet(duS);
true
gap> duOld:=SgpDecOptionsRec.SMALL_GROUPS;;
gap> SgpDecOptionsRec.SMALL_GROUPS:=false;;
gap> PositionSublist(DisplayStringHolonomyComponents(duSk),"|G|=")<>fail;
true
gap> SgpDecOptionsRec.SMALL_GROUPS:=duOld;;
gap> STOP_TEST("SgpDec: documented utilities", 10000);
