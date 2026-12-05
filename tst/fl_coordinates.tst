gap> START_TEST("SgpDec: FL coordinate and action regressions");
gap> LoadPackage("sgpdec", false);;
gap> flrG := SymmetricGroup(4);;
gap> flrChain := ChiefSeries(flrG);;
gap> flrT := FLTransversals(flrChain);;
gap> flrC := FLCascadeGroup(flrChain);;
gap> ForAll(flrG, g -> FLCoords2Perm(Perm2FLCoords(g,flrT),flrT)=g);
true
gap> ForAll(flrG, g -> FLCoords2Perm(Perm2FLCoords(g,flrC),flrC)=g);
true
gap> Length(Set(List(Elements(flrG),g->Perm2FLCoords(g,flrC))))=Size(flrG);
true
gap> ForAll(flrG, g -> Product(Reversed(LevelBuilders(Perm2FLCoords(g,flrC),flrC)))=g);
true
gap> ForAll(flrG, g -> g*Product(LevelKillers(Perm2FLCoords(g,flrC),flrC))=());
true
gap> ForAll(flrG, function(g)
> local residual, killers, i;
> residual:=g; killers:=LevelKillers(Perm2FLCoords(g,flrC),flrC);
> for i in [1..Length(killers)] do
> residual:=residual*killers[i];
> if not residual in flrChain[i+1] then return false; fi;
> od; return true; end);
true
gap> ForAll(flrG,g->ForAll(flrG,h->AsFLCascade(g*h,flrC)=AsFLCascade(g,flrC)*AsFLCascade(h,flrC)));
true
gap> Size(flrC)=Size(flrG);
true
gap> ForAll(ValidPoints(flrC),x->AsFLPoint(AsFLCoords(x,flrC),flrC)=x);
true
gap> TestFLCosetAction(flrG,flrC);
true
gap> flrIso:=IsomorphismPermGroup(flrC);;
gap> Size(Range(flrIso))=Size(flrG);
true
gap> flrQ:=FLCascadeGroup([flrG,AlternatingGroup(4)]);;
gap> Size(flrQ)=2;
true
gap> AsFLCascade((1,2,3),flrQ)=One(flrQ);
true
gap> flrD:=Group((1,2,3,4),(1,2)(3,4));;
gap> flrDC:=FLCascadeGroup([flrD,Stabilizer(flrD,[1,3],OnSets),Stabilizer(flrD,1)],1);;
gap> ForAll([1..4],x->AsFLPoint(AsFLCoords(x,flrDC),flrDC)=x);
true
gap> ForAll(flrD,g->AsFLPermutation(AsFLCascade(g,flrDC),flrDC)=g);
true
gap> ForAll([1..4],x->ForAll(flrD,g->AsFLPoint(OnCoordinates(AsFLCoords(x,flrDC),AsFLCascade(g,flrDC)),flrDC)=x^g));
true
gap> flrSparse:=Group((2,4,6),(2,4));;
gap> flrSC:=FLCascadeGroup([flrSparse,Stabilizer(flrSparse,2)],2);;
gap> ValidPoints(flrSC);
[ 2, 4, 6 ]
gap> ForAll(flrSparse,g->AsFLPermutation(AsFLCascade(g,flrSC),flrSC)=g);
true
gap> # Canonical representatives, rather than residual group elements.
gap> ForAll(flrG, function(g)
> local reps, i;
> reps := Perm2Reps(g,flrT);
> return Length(reps)=Length(flrT) and
> ForAll([1..Length(flrT)],i->reps[i] in flrT[i]) and
> reps=FLCoords2Reps(Perm2FLCoords(g,flrT),flrT) and
> Reps2Perm(reps)=g and Perm2Reps(g,flrC)=reps;
> end);
true
gap> # Check the default constructor's regular action, even when point 1 is fixed.
gap> flrDefault:=FLCascadeGroup(flrG);;
gap> not HasStabilizedPoint(flrDefault) and Size(DomainOf(flrDefault))=24;
true
gap> ForAll(flrG,g->AsFLCascade(g,flrDefault)=AsFLCascade(g,flrC));
true
gap> flrMulti:=Group((2,3),(4,5));;
gap> flrMultiC:=FLCascadeGroup(flrMulti);;
gap> Size(flrMultiC)=4 and Size(DomainOf(flrMultiC))=4 and Length(ValidPoints(flrMultiC))=4;
true
gap> ForAll(flrMulti,g->FLCoords2Perm(Perm2FLCoords(g,flrMultiC),flrMultiC)=g);
true
gap> # Check both directions of the actual isomorphism, including nonregular coset actions.
gap> flrCheckIso := function(C)
> local iso, H;
> iso:=IsomorphismPermGroup(C); H:=Range(iso);
> return Size(H)=Size(C) and
> ForAll(C,c->PreImagesRepresentative(iso,Image(iso,c))=c) and
> ForAll(H,p->Image(iso,PreImagesRepresentative(iso,p))=p) and
> ForAll(C,c->ForAll(GeneratorsOfGroup(C),d->Image(iso,c*d)=Image(iso,c)*Image(iso,d)));
> end;;
gap> ForAll([flrC,flrDefault,flrMultiC,flrQ,flrDC,flrSC], flrCheckIso);
true
gap> # Non-normal core-free bottom subgroup, with nontrivial stabilizer.
gap> flrStab:=Stabilizer(flrG,1);;
gap> flrCoset:=FLCascadeGroup([flrG,flrStab]);;
gap> Size(flrCoset)=24 and Size(DomainOf(flrCoset))=4;
true
gap> ForAll(flrG,g->g*Inverse(Reps2Perm(Perm2Reps(g,flrCoset))) in flrStab);
true
gap> ForAll(flrG,g->ForAll(flrStab,h->Perm2FLCoords(h*g,flrCoset)=Perm2FLCoords(g,flrCoset)));
true
gap> TestFLCosetAction(flrG,flrCoset) and flrCheckIso(flrCoset);
true
gap> # The point-labelled isomorphism preserves the original labels on a faithful orbit.
gap> flrSparseIso:=IsomorphismPermGroup(flrSC);;
gap> ForAll(flrSparse,g->Image(flrSparseIso,AsFLCascade(g,flrSC))=g);
true
gap> # A projection of the regular action onto a smaller orbit must not be used as an isomorphism.
gap> flrProjected:=FLCascadeGroup(ChiefSeries(flrMulti),2);;
gap> Length(ValidPoints(flrProjected))=2 and Size(DomainOf(flrProjected))=4;
true
gap> flrCheckIso(flrProjected);
true
gap> STOP_TEST("SgpDec: FL coordinate and action regressions", 10000);
