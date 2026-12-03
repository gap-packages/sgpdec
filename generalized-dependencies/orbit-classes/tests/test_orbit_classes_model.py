#!/usr/bin/env python3
"""Independent executable finite-set model. This is NOT native GAP testing."""
from collections import Counter
from itertools import combinations_with_replacement, product
from random import Random
from test_kernel_model import mul, inv, kernel, image, isidem, semigroup, closure, stars

def orbit(gens, seed, action):
    # Index 0 is the artificial seed (distinct from a genuine full-rank image).
    items=[None]; ids={}; reps=[tuple(range(len(gens[0])))]; edges=[]
    for i,a in enumerate(items):
        row=[]
        for g in gens:
            b=action(seed if a is None else a,g)
            if b not in ids:
                ids[b]=len(items);items.append(b);reps.append(mul(reps[i],g))
            row.append(ids[b])
        edges.append(row)
    return items,ids,reps,edges

def scc(edges):
    # Small reference SCC algorithm, independent of GAP/Orb.
    rev=[[] for _ in edges]
    for i,row in enumerate(edges):
        for j in row:rev[j].append(i)
    def reach(a,adj):
        seen={a};q=[a]
        for i in q:
            for j in adj[i]:
                if j not in seen:seen.add(j);q.append(j)
        return seen
    classes=[];idx={}
    for i in range(len(edges)):
        if i in idx:continue
        cl=sorted(reach(i,edges)&reach(i,rev));idx.update((j,len(classes)) for j in cl);classes.append(cl)
    return classes,idx

def model(gens):
    n=len(gens[0]);X=tuple(range(n));st=Counter();seeds=[]
    L,li,lr,le=orbit(gens,X,lambda A,g:tuple(sorted({g[x] for x in A})))
    K,ki,_,ke=orbit(gens,X,lambda k,g:kernel(tuple(k[x] for x in g)))
    ls,ll=scc(le);ks,kl=scc(ke)
    def paired(a):
        start=(0,a);q=[start];paths={start:X}
        for u,v in q:
            st['paired_states']+=1
            for h,g in enumerate(gens):
                i,j=le[u][h],le[v][h]
                if ll[j]!=ll[a]:continue
                w=mul(paths[u,v],g)
                if i==j:return w
                if (i,j) not in paths:paths[i,j]=w;q.append((i,j))
        return None
    out={};groups={};allidems=set();classes={}
    for c in ls:
        a=c[0]
        if a==0 or len(L[a])<=1:continue
        r=lr[a];k=kernel(r)
        if not any(len({k[x] for x in L[b]})==len(L[b]) for b in c):
            st['paired_searches']+=1;r=paired(a)
            if r is None:st['excluded']+=1;seeds.append(('negative',gens,L[a]));continue
            st['paired_positive']+=1;seeds.append(('positive',gens,L[a]));k=kernel(r)
        cl=ks[kl[ki[k]]];st['regular_sccs']+=1
        paths={a:tuple(range(len(L[a])))};q=[a];loops=set()
        for i in q:
            for h,j in enumerate(le[i]):
                if ll[j]!=ll[a]:continue
                p=tuple(L[j].index(gens[h][x]) for x in L[i]);assert sorted(p)==list(range(len(p)))
                t=mul(paths[i],p)
                if j not in paths:paths[j]=t;q.append(j)
                else:loops.add(mul(t,inv(paths[j])))
        H=closure(loops,len(L[a]));assert set(q)==set(c)
        for i in c:
            A=L[i];out[A]=set();classes[A]=tuple(K[b] for b in cl)
            for b in cl:
                kk=K[b]
                if len({kk[x] for x in A})!=len(A):continue
                d={kk[x]:x for x in A};e=tuple(d[x] for x in kk);out[A].add(kk);allidems.add(e)
            assert out[A]
            p=paths[i];groups[A]=frozenset(mul(mul(inv(p),h),p) for h in H)
    return out,groups,allidems,classes,st,seeds

def test(gens,st):
    S=semigroup(gens);E={e for e in S if isidem(e) and len(image(e))>1};I={image(e) for e in E}
    out,G,es,classes,c,seeds=model(gens);assert set(out)==I;assert es==E
    for A in I:
        assert out[A]=={kernel(e) for e in E if image(e)==A}
        expected=frozenset(tuple(A.index(t[x]) for x in A) for t in S if set(t[x] for x in A)==set(A))
        assert G[A]==expected
        # All kernels in the regular class (including those not transversals at A)
        # must equal the union of kernels at all images in its D-class.
        for k in classes[A]:assert any(kernel(e)==k for e in E)
        st['groups']+=1
    st.update(c);st['semigroups']+=1
    if len(E)<len(S):st['not_bands']+=1
    # Determine regularity by exact element test on small semigroups.
    if len(gens[0])<=4 and any(not any(mul(mul(t,u),t)==t for u in S) for t in S):st['nonregular']+=1
    return seeds

if __name__=='__main__':
    rng=Random(20261129);stats=Counter();fixtures={}
    for n in [2,3]:
        for gs in combinations_with_replacement(list(product(range(n),repeat=n)),2):
            for f in test(gs,stats):fixtures.setdefault(f[0],f[1:])
    for n,count in [(4,100),(5,40)]:
        for _ in range(count):
            gs=tuple(tuple(rng.randrange(n) for _ in range(n)) for _ in range(2))
            for f in test(gs,stats):fixtures.setdefault(f[0],f[1:])
    # Degree-12 bounded size structured examples, both regular and nonregular.
    for n in [6,9,12]:
        one=tuple(range(n));cycle=tuple(list(range(1,n))+[0]);swap=(1,0)+one[2:]
        chain=(0,1)+tuple(min(x+1,n-1) for x in range(2,n));collapse=tuple(x%3 for x in range(n))
        for gs in [(cycle,), (swap,chain), (swap,collapse), (swap,chain,collapse)]:
            for f in test(gs,stats):fixtures.setdefault(f[0],f[1:])
    print('MODEL PASS:',dict(stats),flush=True)
    for name,(gs,A) in fixtures.items():print(name,'fixture',[[x+1 for x in g] for g in gs],'root image',[x+1 for x in A],flush=True)
    assert {'positive','negative'}<=fixtures.keys()
