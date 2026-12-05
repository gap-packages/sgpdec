# Genius jumps: cpx(S_n)=2n+1, cpx(M_n)=n.
# Chrystopher L. Nehaniv, Maximal Subsemigroups of Complexity n in
# Transformation Monoids of Complexity 2n+1 (2026).
# arXiv:2612.02521v1 [math.GR], https://arxiv.org/abs/2612.02521v1
# GAP 4, right actions; no package needed for construction.
# Manuscript labels (c,z) are zero-based. GAP point = c*(2*n+4)+z+1.
# The final point is the common fixed point *, and is included in all ranks.

GJAssert := function(ok, msg)
    if not ok then Error(msg); fi;
end;;

GJImage := function(X, t)
    return Set(List(X, x -> x^t));
end;;

# A level consists of actual transformation generators, its local identity,
# and the expected group order. The permutation representation is obtained
# by restriction to the identity image, not by viewing the maps as units.
GJLevel := function(e, gens, order)
    return rec(identity := e, generators := gens, order := order);
end;;

GJStep := function(words, essential)
    return rec(words := words, essential := essential);
end;;

# All row generators and dependency words, without enumerating T_n or Q_n.
GJRows := function(n)
    local m, id, d, e, a, gens, levels, steps, i, p, q, tau, lift;
    GJAssert(IsInt(n) and n >= 1, "n must be a positive integer");
    m := 9;
    id := Transformation([1..m]);
    d := Transformation([2,1,3,5,4,6,8,7,9]);
    e := Transformation([5,2,2,8,5,6,2,8,9]);
    a := d;
    gens := [d];
    levels := [GJLevel(id, [d], 2)];
    steps := [];
    for i in [2..n] do
        p := Transformation(Concatenation([1..m],
                      List([1..m], x -> x^a), [1..m]));
        tau := Transformation(List([1..3*m], x -> 1+((x-1+m) mod (3*m))));
        q := tau^2*p*tau;
        lift := f -> p*f;
        GJAssert(p*q*p = lift(a), "row dependency identity failed");
        gens := Concatenation([tau,p], List(gens,lift));
        levels := Concatenation([GJLevel(Transformation([1..3*m]),[tau],3)],
            List(levels, l -> GJLevel(lift(l.identity),
                                     List(l.generators,lift),l.order)));
        steps := Concatenation([GJStep([[q,p]],true)],
            List(steps, s -> GJStep(List(s.words,w -> List(w,lift)),true)));
        d := lift(d); e := lift(e); a := tau;
        m := 3*m;
    od;
    return rec(degree := m, generators := gens, e := e, d := d,
               levels := levels, steps := steps,
               T := Monoid(Concatenation([Transformation([1..m])],gens)),
               Q := Monoid(Concatenation([Transformation([1..m]),e],gens)));
end;;

# S_n only, together with all witnesses. No orbit saturation or full enumeration.
GeniusJumpData := function(n)
    local rows,m,k,b,N,X,id,point,decode,up,low,lowLift,fa,fb,E,D,Ed,g,
          A,B0,r0,r1,r2,rr,L,F,col0,trans,cyc,collapse,ugens,lgens,sgens,
          levels,steps,r,Y,pi,pr,words,pair,a,bb,c,makeCollapse,j,
          gr,tc,cc,zero;
    rows := GJRows(n); m := rows.degree; k := n+2; b := 2*k;
    N := m*b+1; X := [1..N]; id := Transformation(X);
    # point takes manuscript (zero-based) labels. decode returns these labels.
    point := function(c,z)
        GJAssert(c>=0 and c<m and z>=0 and z<b, "invalid grid point");
        return c*b+z+1;
    end;
    decode := function(x)
        if x=N then return "*"; fi;
        GJAssert(x>=1 and x<N, "invalid point");
        return [QuoInt(x-1,b),(x-1) mod b];
    end;
    # Internally the row and column coordinates are both one-based.
    up := function(t)
        return Transformation(Concatenation(
            List([1..m*b], x -> b*((1+QuoInt(x-1,b))^t-1)
                                   +1+((x-1) mod b)), [N]));
    end;
    A := [1..k]; B0 := Difference(A,[3]);
    fa := Transformation(Concatenation(A,[2,3,1],[4..k]));
    fb := Transformation(Concatenation([k+1..b],[k+1..b]));
    E := Transformation(Concatenation(List([1..m*b],function(x)
        local y,z;
        y := (1+QuoInt(x-1,b))^rows.e; z := 1+((x-1) mod b);
        if y=5 then return b*(y-1)+z^fb; fi;
        return b*(y-1)+z^fa;
    end),[N]));
    D := up(rows.d); Ed := D*E*D; g := E*Ed*E;
    # Low maps: row fibre e^{-1}(1) in manuscript labels, output row 1.
    low := function(f)
        return Transformation(Concatenation(List([1..m*b],function(x)
            if (1+QuoInt(x-1,b))^rows.e=2 then
                return b+(1+((x-1) mod b))^f;
            fi;
            return N;
        end),[N]));
    end;
    rr := ShallowCopy(A); rr[3]:=2; r0:=Transformation(rr);
    rr := ShallowCopy(A); rr[1]:=3; r1:=Transformation(rr);
    rr := ShallowCopy(A); rr[2]:=1; r2:=Transformation(rr);
    L := List([r0,r1,r2], r -> low(fa*r)); F:=L[1]; col0:=fa*r0;
    lowLift := h -> low(col0*h);
    # Full T(B0): transposition, cycle, elementary collapse (plus F).
    trans:=ShallowCopy(A); trans[1]:=2; trans[2]:=1;
    cyc:=ShallowCopy(A);
    for j in [1..Length(B0)] do cyc[B0[j]]:=B0[1+(j mod Length(B0))]; od;
    collapse:=ShallowCopy(A); collapse[B0[Length(B0)]]:=B0[Length(B0)-1];
    ugens:=List(rows.generators,up);
    lgens:=Concatenation(L,List([trans,cyc,collapse], h -> lowLift(Transformation(h))));
    sgens:=Set(Concatenation([id],ugens,[E],lgens));
    zero:=F*D*F;
    GJAssert(zero=Transformation(List(X,x->N)),"zero identity failed");
    # Actual subgroup generators and explicit translator words for all steps.
    levels:=List(rows.levels,l -> GJLevel(up(l.identity),List(l.generators,up),l.order));
    steps:=List(rows.steps,s -> GJStep(List(s.words,w -> List(w,up)),true));
    Add(levels,GJLevel(E,[g],9));
    Add(steps,GJStep([[Ed,E]],true));
    Add(steps,GJStep([[L[2],L[3],L[1]]],n=1));
    for r in Reversed([2..n+1]) do
        Y:=B0{[1..r]};
        pi:=Transformation(List(A,function(x)
            if x in Y then return x; fi; return Y[1];
        end));
        pr:=lowLift(pi);
        tc:=ShallowCopy(A); tc[Y[1]]:=Y[2]; tc[Y[2]]:=Y[1];
        cc:=ShallowCopy(A);
        for j in [1..r] do cc[Y[j]]:=Y[1+(j mod r)]; od;
        gr:=List([tc,cc],h->lowLift(pi*Transformation(h)));
        Add(levels,GJLevel(pr,Set(gr),Factorial(r)));
        if r>2 then
            words:=[]; c:=Y[r];
            makeCollapse:=function(src,dst)
                local h;
                h:=ShallowCopy(A); h[src]:=dst;
                return lowLift(pi*Transformation(h));
            end;
            # All transpositions, not just a single normally generating one.
            for pair in Combinations(Y{[1..r-1]},2) do
                a:=pair[1]; bb:=pair[2];
                Add(words,[makeCollapse(a,c),makeCollapse(bb,a),makeCollapse(c,bb)]);
            od;
            Add(steps,GJStep(words,true));
        fi;
    od;
    return rec(n:=n,degree:=N,X:=X,sink:=N,point:=point,decode:=decode,
        rowData:=rows, B0:=List(B0,x->x-1), rowFibre:=Filtered([0..m-1],c->(c+1)^rows.e=2),
        E:=E,D:=D,Ed:=Ed,g:=g,F:=F,L:=L,zero:=zero,
        upperGenerators:=ugens,lowerGenerators:=lgens,SGenerators:=sgens,
        S:=Monoid(sgens), JRank:=5*k+1, JSize:=4*9^n,
        U:=Monoid(Concatenation([id],ugens,[E])),
        levels:=levels,steps:=steps, expectedComplexities:=[2*n+1,n]);
end;;

# One-sided orbit saturation with economical additional generators.
# Close under upper generators first. Whenever multiplication by E gives a
# new map, retain that map (NOT E) as an additional generator of M_n.
GJReducedOrbit := function(seeds, upper, E, left)
    local seen,queue,ti,ei,extra,add,act,f,t,h;
    queue:=ShallowCopy(seeds); seen:=Set(queue); ti:=1; ei:=1; extra:=[];
    act:=function(f,t)
        if left then return t*f; fi; return f*t;
    end;
    add:=function(h)
        if h in seen then return false; fi;
        AddSet(seen,h); Add(queue,h); return true;
    end;
    while true do
        while ti<=Length(queue) do
            f:=queue[ti]; ti:=ti+1;
            for t in upper do add(act(f,t)); od;
        od;
        if ei>Length(queue) then break; fi;
        f:=queue[ei]; ei:=ei+1; h:=act(f,E);
        if add(h) then Add(extra,h); fi;
    od;
    return rec(size:=Length(seen),extra:=extra);
end;;

# If u,v are upper-middle words, u*L_i*v=(u*L_i)*(L_i*v) since L_i^2=L_i.
# For h in the lifted full lower monoid, u*h*v=(u*F)*h*(F*v).
# Thus these one-sided orbit representatives, the upper and lower generators
# generate exactly the complement of J, without enumerating S or M.
GJBuildM := function(data)
    local l,r,gens;
    l:=GJReducedOrbit(data.L,data.upperGenerators,data.E,true);
    r:=GJReducedOrbit(data.L,data.upperGenerators,data.E,false);
    gens:=Set(Concatenation([Transformation(data.X)],data.upperGenerators,
                            data.lowerGenerators,l.extra,r.extra));
    data.MGenerators:=gens; data.M:=Monoid(gens);
    data.oneSidedOrbitSizes:=[l.size,r.size];
    data.additionalOrbitGeneratorCounts:=[Length(l.extra),Length(r.extra)];
    return data.M;
end;;

# Default entry point: both S_n and M_n.
GeniusJump := function(n)
    local data;
    data:=GeniusJumpData(n); GJBuildM(data); return data;
end;;

# Restrict a transformation to a permutation of the specified image.
GJRestriction := function(Y,t)
    local pos,x;
    pos:=[];
    for x in [1..Length(Y)] do pos[Y[x]]:=x; od;
    GJAssert(GJImage(Y,t)=Y,"restriction is not a permutation");
    return PermList(List(Y,x->pos[x^t]));
end;;

# Checks the displayed certificates, not the complete translator sets.
# For essential steps verifies ordinary generation. At the critical interface
# verifies normal generation only; does NOT assert failure of essentiality.
GJCheckDependencies := function(data)
    local X,images,groups,lev,Y,t,i,u,v,Yu,Yv,pos,orbit,step,w,f,h,p,
          perms,GL,H,normal,result;
    X:=data.X; images:=[]; groups:=[];
    GJAssert(Length(data.levels)=2*data.n+1,"wrong number of levels");
    GJAssert(Length(data.steps)=2*data.n,"wrong number of steps");
    for lev in data.levels do
        Y:=GJImage(X,lev.identity); Add(images,Y);
        GJAssert(lev.identity^2=lev.identity,"identity not idempotent");
        for t in lev.generators do
            GJAssert(lev.identity*t=t and t*lev.identity=t,"wrong local identity");
        od;
        Add(groups,Group(List(lev.generators,t->GJRestriction(Y,t))));
        GJAssert(Size(groups[Length(groups)])=lev.order,"wrong subgroup order");
    od;
    result:=[];
    for i in [1..Length(data.steps)] do
        u:=data.levels[i].identity; v:=data.levels[i+1].identity;
        Yu:=images[i]; Yv:=images[i+1]; GL:=groups[i+1];
        GJAssert(u*v=v and v*u=v and Length(Yv)<Length(Yu) and IsSubset(Yu,Yv),
                 "identities are not strictly nested");
        pos:=[]; for p in [1..Length(Yu)] do pos[Yu[p]]:=p; od;
        orbit:=Set(Orbit(groups[i],Set(List(Yv,x->pos[x])),OnSets));
        step:=data.steps[i]; perms:=[];
        for w in step.words do
            for f in w do
                Y:=GJImage(X,f);
                GJAssert(f^2=f and Y=GJImage(Yu,f) and IsSubset(Yu,Y),
                         "translator conditions failed");
                GJAssert(Set(List(Y,x->pos[x])) in orbit,"translator image not in orbit");
            od;
            h:=Product(w);
            GJAssert(GJImage(Yv,h)=Yv,"translator word does not permute smaller image");
            p:=GJRestriction(Yv,v*h*v);
            GJAssert(p in GL,"word does not represent element of lower subgroup");
            Add(perms,p);
        od;
        H:=Subgroup(GL,perms); normal:=NormalClosure(GL,H);
        GJAssert(normal=GL,"normal generation failed");
        if step.essential then GJAssert(H=GL,"ordinary generation failed"); fi;
        Add(result,rec(step:=i,upperRank:=Length(Yu),lowerRank:=Length(Yv),
            upperOrder:=Size(groups[i]),lowerOrder:=Size(GL),orbitSize:=Length(orbit),
            witnessGroupOrder:=Size(H),normalClosureOrder:=Size(normal),
            essentialCertified:=H=GL));
    od;
    return result;
end;;

# Optional FULL enumeration: recommended only for n=1,2.
# This checks equality of actual element sets, not just cardinalities.
GJCheckEnumeration := function(data)
    local ss,mm,j;
    if not IsBound(data.M) then GJBuildM(data); fi;
    ss:=AsSet(data.S); mm:=AsSet(data.M);
    j:=Filtered(ss,t->Length(GJImage(data.X,t))=data.JRank);
    GJAssert(Length(j)=data.JSize,"wrong middle class size");
    GJAssert(Difference(ss,j)=mm,"M differs from the complement of J");
    GJAssert(ForAll(data.levels,l->l.identity in ss and
                   ForAll(l.generators,t->t in ss)),"group witness not in S");
    GJAssert(ForAll(data.steps,s->ForAll(s.words,w->ForAll(w,t->t in ss))),
             "translator witness not in S");
    if data.n=1 then GJAssert(Length(ss)=795 and Length(mm)=759,"n=1 size mismatch"); fi;
    if data.n=2 then GJAssert(Length(ss)=46354 and Length(mm)=46030,"n=2 size mismatch"); fi;
    return rec(SSize:=Length(ss),MSize:=Length(mm),JSize:=Length(j),
               rankDistribution:=Collected(List(ss,t->Length(GJImage(data.X,t)))));
end;;

# The strict critical-dependency examples from the accompanying note.
# degree=5: minimum order 26; degree=4: minimum degree, order 145.
GJStrictExample := function(degree)
    local X,d,e,f,A,trans,cyc,Ggens,gens,S,orbit,translators,words,P,GL,
          upper,ss,t;
    GJAssert(degree=4 or degree=5,"strict example degree must be 4 or 5");
    X:=[1..degree];
    if degree=5 then
        d:=Transformation([3,4,1,2,5]); e:=Transformation([1,2,1,2,5]);
        f:=Transformation([1,2,2,1,5]); A:=[1,2,5];
    else
        d:=Transformation([2,3,1,4]); e:=Transformation([1,2,2,4]);
        A:=[1,2,4];
    fi;
    trans:=ShallowCopy(X); trans[A[1]]:=A[2]; trans[A[2]]:=A[1];
    cyc:=ShallowCopy(X); cyc[A[1]]:=A[2]; cyc[A[2]]:=A[3]; cyc[A[3]]:=A[1];
    Ggens:=List([trans,cyc],p->e*Transformation(p));
    gens:=Concatenation([Transformation(X),d,e],Ggens);
    if degree=5 then Add(gens,f); fi;
    S:=Monoid(Set(gens)); ss:=AsSet(S);
    upper:=Group([GJRestriction(X,d)]);
    orbit:=Set(Orbit(upper,A,OnSets));
    translators:=Filtered(ss,t->t^2=t and GJImage(X,t) in orbit);
    words:=AsSet(Monoid(translators));
    P:=Group(List(Filtered(words,t->GJImage(A,t)=A),t->GJRestriction(A,t)));
    GL:=Group(List(Ggens,t->GJRestriction(A,t)));
    GJAssert(Size(P)=2 and Size(GL)=6 and NormalClosure(GL,P)=GL,"strict dependency failed");
    if degree=5 then
        GJAssert(Length(ss)=26 and Length(translators)=4,"5-point size mismatch");
    else
        GJAssert(Length(ss)=145 and Length(translators)=6,"4-point size mismatch");
    fi;
    return rec(S:=S,degree:=degree,upper:=upper,lowerGenerators:=Ggens,
        lowerIdentity:=e,lowerImage:=A,translators:=translators,
        translatorGroup:=P,lowerGroup:=GL,order:=Length(ss));
end;;
