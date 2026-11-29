#!/usr/bin/env python3
"""Independent executable finite model, not GAP integration testing.
Zero-based points; brute enumerates transformations and all small subgroups.
Checks the new labelled graph, canonical transfer, and search relaxations.
"""
from itertools import product, permutations
from functools import lru_cache
from random import Random
import json

def mul(a,b): return tuple(b[x] for x in a)
def img(U,t): return frozenset(t[x] for x in U)
def semigroup(gens):
    seen=set(gens); queue=list(seen)
    for a in queue:
        for b in gens:
            c=mul(a,b)
            if c not in seen: seen.add(c);queue.append(c)
    return frozenset(seen)
def group(gens,n): return semigroup(list(gens)+[tuple(range(n))])
def perm_on(t,U,n): return tuple(t[x] if x in U else x for x in range(n))
def inv(p): return tuple(p.index(x) for x in range(len(p)))
@lru_cache(None)
def normal(M,P): return group([mul(mul(inv(g),p),g) for g in M for p in P],len(next(iter(M))))
@lru_cache(None)
def canonical(M,P):
    while True:
        N=normal(M,P)
        if N==M or N==P:return N
        M=N
@lru_cache(None)
def subgroups(M):
    n=len(next(iter(M))); q=[group([],n)]; seen=set(q)
    for H in q:
        for x in M-H:
            K=group(list(H)+[x],n)
            if K not in seen:seen.add(K);q.append(K)
    return tuple(q)
def support(G):return {i for g in G for i,x in enumerate(g) if i!=x}
def core(G,V):return frozenset.intersection(*(img(V,g) for g in G))

class Model:
    def __init__(self,S):
        self.S=S;self.n=len(next(iter(S)));self.X=frozenset(range(self.n)); self.I=tuple(t for t in S if mul(t,t)==t)
        self.Y=tuple(sorted({img(self.X,e) for e in self.I if len(img(self.X,e))>1},key=lambda U:(len(U),sorted(U))))
        self.M={U:frozenset(perm_on(t,U,self.n) for t in S if img(U,t)==U) for U in self.Y}
        self.Y=tuple(U for U in self.Y if len(self.M[U])>1)
        self.checked=0
    def translators(self,U,G,V):
        orb={img(V,g) for g in G};ts=[e for e in self.I if img(self.X,e) in orb]
        assert all(img(U,e)==img(self.X,e) for e in ts)
        return orb,ts
    @lru_cache(None)
    def brute(self,U,G,V):
        orb,ts=self.translators(U,G,V)
        return frozenset(perm_on(t,V,self.n) for t in semigroup(ts) if img(V,t)==V)
    @lru_cache(None)
    def graph(self,U,G,V):
        orb,ts=self.translators(U,G,V)
        base=tuple(sorted(V));paths={V:base};q=[V];gens=[]
        for A in q:
            for t in ts:
                im=tuple(t[x] for x in paths[A]);B=frozenset(im)
                if len(B)!=len(V):continue
                assert B in orb
                if B not in paths:paths[B]=im;q.append(B)
                p=list(range(self.n))
                for a,b in zip(base,im):p[a]=base[paths[B].index(b)]
                gens.append(tuple(p))
        P=group(gens,self.n)
        assert P==self.brute(U,G,V)
        assert P<=self.M[V]
        assert support(P)<=V-core(G,V)
        self.checked+=1
        return P
    def transfer(self,U,G,V,critical):
        P=self.graph(U,G,V)
        return canonical(self.M[V],P) if critical else P
    def run(self,critical,exhaustive=False,restricted=False):
        @lru_cache(None)
        def L(U,G):
            best=1
            for V in self.Y:
                if not V<U:continue
                P=self.graph(U,G,V)
                if len(P)==1:continue
                if exhaustive:
                    choices=[H for H in subgroups(self.M[V]) if len(H)>1 and (normal(H,P&H)==H if critical else H<=P)]
                elif restricted:
                    M=self.M[V];choices=[M] if (normal(M,P)==M if critical else P==M) else []
                else:choices=[self.transfer(U,G,V,critical)]
                for H in choices:best=max(best,1+L(V,H))
            return best
        return max((L(U,self.M[U]) for U in self.Y),default=0)
    def optimistic(self,critical):
        R={}
        for U in self.Y:
            vals=[1]
            for V in self.Y:
                if not V<U:continue
                d=len(V-core(self.M[U],V))
                if d>=2:vals.append(1+(R[V] if critical else min(R[V],d-1)))
            R[U]=min(max(vals),len(U)-1 if critical else len(support(self.M[U]))-1)
        return R
    def join_can(self,critical,target):
        cur=dict(self.M);cur={U:G for U,G in cur.items() if len(G)>1}
        for _ in range(1,target):
            nxt={}
            for U,G in cur.items():
                for V in self.Y:
                    if not V<U:continue
                    H=self.transfer(U,G,V,critical)
                    if len(H)>1:nxt[V]=group(list(nxt.get(V,()))+list(H),self.n)
            cur=nxt
            if not cur:return False
        return bool(cur)
    def pruned(self,critical):
        R=self.optimistic(critical); best=0;frontier={U:[] for U in self.Y}
        def visit(U,G,b):
            nonlocal best
            best=max(best,b)
            if b+min(R[U],len(U)-1 if critical else len(support(G))-1)-1<=best:return
            if any(a>=b and H>=G for H,a in frontier[U]):return
            frontier[U]=[(H,a) for H,a in frontier[U] if not (b>=a and G>=H)]+[(G,b)]
            seen=set()
            for V in self.Y:
                if not V<U or V in seen:continue
                d=len(V-core(G,V))
                if d<2 or b+(R[V] if critical else min(R[V],d-1))<=best:continue
                seen.update(img(V,g) for g in G)
                P=self.graph(U,G,V)
                if len(P)>1:visit(V,self.transfer(U,G,V,critical),b+1)
        for U in reversed(self.Y):visit(U,self.M[U],1)
        return best

def tower(n):return frozenset(t for t in product(range(n),repeat=n) if all(t[i]==i for i in range(max(0,len(set(t))-3))))
def prod(A,B):
    n=len(next(iter(A)));return frozenset(a+tuple(n+x for x in b) for a in A for b in B)

def main():
    results=[]; total=0
    M=group(list(permutations(range(4))),4)
    for P in subgroups(M):
        Q=canonical(M,P)
        assert normal(Q,P&Q)==Q and all(H<=Q for H in subgroups(M) if normal(H,P&H)==H)
    print('S4: all',len(subgroups(M)),'translator subgroups checked against all candidate subgroups')
    ex26=semigroup([tuple(x-1 for x in a) for a in [[1,2,3,4,5],[3,4,1,2,5],[1,2,1,2,5],[2,1,2,1,5],[2,5,2,5,1],[1,2,2,1,5]]]);assert len(ex26)==26
    T3=tower(3);C2=group([(1,0)],2)
    cases=[('T3',T3,2,2),('26',ex26,2,2),('T3xC2',prod(T3,C2),2,2),('T3xT3',prod(T3,T3),2,2),('B4',tower(4),2,3)]
    rng=Random(617)
    for i in range(35):
        n=3 if i<15 else 4
        gens=[tuple(rng.randrange(n) for _ in range(n)) for _ in range(3)]
        cases.append((f'random-{i}',semigroup(gens),None,None))
    for name,S,ee,cc in cases:
        A=Model(S); row={'case':name,'size':len(S)}
        for critical,expected,tag in [(False,ee,'essential'),(True,cc,'critical')]:
            can=A.run(critical); brute=A.run(critical,exhaustive=True); restricted=A.run(critical,restricted=True)
            assert can==brute==A.pruned(critical),(name,tag,can,brute,A.pruned(critical))
            assert restricted<=can<=max(A.optimistic(critical).values(),default=0)
            assert all(A.join_can(critical,k) for k in range(1,can+1))
            if expected is not None:assert can==expected,(name,tag,can,expected)
            row[tag]=can;row['restricted_'+tag]=restricted
        total+=A.checked
        if not name.startswith('random'):print(json.dumps(row))
        results.append(row)
    print(f'PASS: {len(cases)} semigroups; {total} labelled-graph/translator-semigroup equality checks; exhaustive subgroup chains, dominance/orbit pruning and optimistic upper bounds agree.')
if __name__=='__main__':main()
