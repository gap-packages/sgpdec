#!/usr/bin/env python3
"""Independent finite model of exact kernel stars and streaming labelled forest.
Not native GAP execution. Right actions; 0-based point coordinates.
"""
from itertools import product
from random import Random
from collections import defaultdict, Counter
from pathlib import Path
import json, os, subprocess, tempfile, time

def mul(a,b): return tuple(b[x] for x in a)
def inv(a): return tuple(a.index(i) for i in range(len(a)))
def closure(gens,r):
    one=tuple(range(r)); seen={one}; q=[one]; gens=set(gens)
    for a in q:
        for b in gens:
            c=mul(a,b)
            if c not in seen:seen.add(c);q.append(c)
    return frozenset(seen)
def kernel(t):
    seen={};return tuple(seen.setdefault(x,len(seen)) for x in t)
def restrict(k,W): return kernel(tuple(k[x] for x in W))
def image(t): return tuple(sorted(set(t)))
def isidem(t): return all(t[x]==x for x in t)
def semigroup(gens):
    seen=set(gens);q=list(seen)
    for a in q:
        for b in gens:
            c=mul(a,b)
            if c not in seen:seen.add(c);q.append(c)
    return seen

class Forest:
    def __init__(self,m,r):
        self.r=r;self.one=tuple(range(r));self.parent=list(range(m));self.weight=[self.one]*m;self.size=[1]*m;self.G=[closure([],r) for _ in range(m)]
    def find(self,i):
        p=self.one
        while self.parent[i]!=i:
            p=mul(p,self.weight[i]);i=self.parent[i]
        return i,p
    def edge(self,i,j,p):
        a,x=self.find(i);b,y=self.find(j);q=mul(mul(inv(x),p),y)
        if a==b:
            if q not in self.G[a]:self.G[a]=closure(self.G[a]|{q},self.r)
            return
        if self.size[a]>self.size[b]:a,b=b,a;q=inv(q)
        self.parent[a]=b;self.weight[a]=q;self.size[b]+=self.size[a]
        self.G[b]=closure(self.G[b]|{mul(mul(inv(q),g),q) for g in self.G[a]},self.r)
        self.G[a]=None
    def group(self,i):
        a,p=self.find(i)
        return frozenset(mul(mul(p,g),inv(p)) for g in self.G[a])

def path_group(A,edges,base):
    # Independent reference: reachable (vertex, actual bijection) pairs.
    r=len(A[base]);one=tuple(range(r));out=defaultdict(list)
    for i,j,p in edges:out[i].append((j,p))
    seen={(base,one)};q=list(seen)
    for i,p in q:
        for j,t in out[i]:
            x=(j,mul(p,t))
            if x not in seen:seen.add(x);q.append(x)
    return frozenset(p for i,p in seen if i==base)

def explicit_edges(A,idem):
    ix={a:i for i,a in enumerate(A)};r=len(A[0]);out=[]
    for f in idem:
        B=image(f)
        if B not in ix:continue
        for i,a in enumerate(A):
            im=tuple(f[x] for x in a)
            if len(set(im))==r:out.append((i,ix[B],tuple(B.index(x) for x in im)))
    return out

def stars(A,ks,base,early_order=None):
    r=len(A[0]);W=sorted(set().union(*map(set,A)));seen=set();f=Forest(len(A),r);edges=[];stats=Counter()
    for k in ks:
        stats['candidates']+=1
        B=[(i,tuple(k[x] for x in a)) for i,a in enumerate(A)]
        B=[(i,b) for i,b in B if len(set(b))==r]
        if not B:stats['no_transversal']+=1;continue
        sig=restrict(k,W)
        if sig in seen:stats['duplicates']+=1;continue
        seen.add(sig);stats['restrictions']+=1
        i,a=B[0]
        for j,b in B[1:]:
            p=tuple(b.index(x) for x in a);f.edge(i,j,p);edges.extend(((i,j,p),(j,i,inv(p))));stats['star_edges']+=2
            if early_order and len(f.G[f.find(base)[0]])==early_order:return f.group(base),edges,stats
    return f.group(base),edges,stats

def normal(M,P,r):return closure([mul(mul(inv(g),p),g) for g in M for p in P],r)
def canonical(M,P,r):
    if M==P or len(P)==1:return P
    while True:
        N=normal(M,P,r)
        if N==M:return N
        M=N

def subgroup_all(M,r):
    q=[closure([],r)];seen=set(q)
    for H in q:
        for g in M-H:
            K=closure(H|{g},r)
            if K not in seen:seen.add(K);q.append(K)
    return q

class ExplicitModel:
    def __init__(self,S):
        self.S=S;self.n=len(next(iter(S)));self.I=defaultdict(list);self.M={}
        for t in S:
            if isidem(t):self.I[image(t)].append(t)
        for U in self.I:
            if len(U)<2:continue
            perms=frozenset(tuple(U.index(t[x]) for x in U) for t in S if set(t[x] for x in U)==set(U))
            if len(perms)>1:self.M[U]=perms
        self.count=0
    def P(self,U,G,V,verify=True):
        A=sorted({tuple(sorted(U[g[U.index(x)]] for x in V)) for g in G});base=A.index(V)
        I=[e for B in A for e in self.I[B]];ks=sorted(set(map(kernel,I)))
        # Check the saturated membership property against actual idempotents.
        if verify:
            actual={(image(e),kernel(e)) for e in I}
            assert actual=={(B,k) for k in ks for B in A if len({k[x] for x in B})==len(B)}
        P,edges,stats=stars(A,ks,base)
        if verify:
            ref=path_group(A,explicit_edges(A,I),base)
            assert P==ref==path_group(A,edges,base)
            assert stars(A,ks,base,len(self.M[V]))[0]==P
        assert P<=self.M[V];self.count+=1;return P
    def maximum(self,critical):
        from functools import lru_cache
        Y=sorted(self.M,key=lambda U:(len(U),U)); ys={U:set(U) for U in Y}
        @lru_cache(None)
        def f(U,G):
            best=1
            for V in Y:
                if len(V)>=len(U):break
                if not ys[V]<ys[U]:continue
                # Complete upper point orbits fixed by every translator.
                orb=[set(U[g[U.index(x)]] for x in V) for g in G]
                if len(ys[V]-set.intersection(*orb))<2:continue
                P=self.P(U,G,V)
                if len(P)>1:best=max(best,1+f(V,canonical(self.M[V],P,len(V)) if critical else P))
            return best
        return max((f(U,self.M[U]) for U in Y),default=0)

def generated_tests():
    rng=Random(20261129);cnt=0
    # General reversible labelled multigraphs, including disconnected components
    # that acquire loops before merging and distinct parallel edge labels.
    for _ in range(500):
        m=rng.randrange(1,8);r=rng.randrange(2,6);edges=[];f=Forest(m,r)
        for _ in range(rng.randrange(1,30)):
            a,b=rng.randrange(m),rng.randrange(m);p=list(range(r));rng.shuffle(p);p=tuple(p)
            f.edge(a,b,p);edges.extend(((a,b,p),(b,a,inv(p))))
        for i in range(m):assert f.group(i)==path_group([list(range(r))]*m,edges,i)
        cnt+=1
    print(f'PASS {cnt} random reversible labelled multigraphs: exact root permutation sets',flush=True)
    total=0;models=[]
    for n in [3,4]:
        for _ in range(35):
            gens=[tuple(rng.randrange(n) for _ in range(n)) for _ in range(rng.randrange(2,5))]
            models.append(ExplicitModel(semigroup(gens)))
        models.append(ExplicitModel(set(product(range(n),repeat=n))))
    for m in models:
        for U,M in m.M.items():
            for V in m.M:
                if set(V)<set(U):
                    for G in subgroup_all(M,len(U)):m.P(U,G,V)
        total+=m.count
    print(f'PASS {len(models)} explicit semigroups, {total} subgroup-specific exact translator comparisons',flush=True)

def read_gj():
    # GAP supplies only the input generators. Enumeration and all group
    # and dependency calculations below remain independent Python models.
    constructor = Path(__file__).resolve().parent / 'generators' / 'genius_jumps.g'
    gap = os.environ.get('GAPCMD', 'gap')
    if '/' in gap:
        gap = str(Path(gap).expanduser().resolve())
    code = 'Read(' + json.dumps(str(constructor), ensure_ascii=False) + ');;\n' + r"""
GJExportStream := OutputTextFile("generators.txt", false);;
SetPrintFormattingStatus(GJExportStream, false);;
for GJExportN in [1,2] do
    GJExportData := GeniusJump(GJExportN);;
    for GJExportPair in [["S",GJExportData.SGenerators],
                         ["M",GJExportData.MGenerators]] do
        for GJExportT in GJExportPair[2] do
            PrintTo(GJExportStream, GJExportPair[1], GJExportN, " ",
                JoinStringsWithSeparator(List(GJExportData.X,
                    x -> String((x^GJExportT)-1)), ","), "\n");
        od;
    od;
od;
CloseStream(GJExportStream);;
Print("GENIUS INPUT EXPORT PASSED\n");
QUIT_GAP(0);
"""
    out = {}
    with tempfile.TemporaryDirectory(prefix='sgpdec-gj-') as tmp:
        result = subprocess.run([gap, '-q', '-b', '-A', '-r', '--quitonbreak'],
                                input=code, text=True, cwd=tmp,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        if result.returncode or 'GENIUS INPUT EXPORT PASSED' not in result.stdout.splitlines():
            raise RuntimeError('GAP generator export failed:\n' + result.stdout)
        for line in (Path(tmp) / 'generators.txt').read_text().splitlines():
            label, row = line.split(' ', 1)
            out.setdefault(label, []).append(tuple(map(int, row.split(','))))
    assert set(out) == {f'{x}{i}' for x in 'MS' for i in [1,2]}, out.keys()
    for label, gens in out.items():
        n = int(label[1:])
        degree = 2*(n+2)*3**(n+1)+1
        assert gens and all(len(t)==degree and all(0<=x<degree for x in t)
                            for t in gens), label
    return out

def gj_explicit(gens,limit=150000):
    # Direct transformation enumeration with packed uint16 (not kernel SCC).
    import numpy as np
    n=len(gens[0]);dt=np.dtype('<u2');gs=[np.array(g,dtype=dt) for g in gens];q=list(dict.fromkeys(g.tobytes() for g in gs));seen=set(q)
    for a in q:
        t=np.frombuffer(a,dtype=dt)
        for g in gs:
            b=g[t].tobytes()
            if b not in seen:
                seen.add(b);q.append(b)
                if len(q)>limit:raise RuntimeError('explicit enumeration cap')
    return q,dt

def genius_small():
    import numpy as np
    data=read_gj()
    for label in ['M1','S1','M2','S2']:
        t=time.monotonic();q,dt=gj_explicit(data[label]);n=len(data[label][0]);A=np.frombuffer(b''.join(q),dtype=dt).reshape(-1,n)
        I=defaultdict(list)
        for row in A[np.all(A[np.arange(len(A))[:,None],A]==A,axis=1)]:
            e=tuple(map(int,row));I[image(e)].append(e)
        # exact full permutator groups via all ambient transformations,
        # vectorized for each image, independently of kernel SCC machinery.
        M={}
        for U in I:
            if len(U)<2:continue
            a=A[:,U];rows=a[np.all(np.sort(a,axis=1)==np.array(U),axis=1)]
            if len(rows)==0:raise AssertionError('missing identity')
            perms=frozenset(tuple(U.index(int(x)) for x in row) for row in np.unique(rows,axis=0))
            if len(perms)>1:M[U]=perms
        m=ExplicitModel.__new__(ExplicitModel);m.I=I;m.M=M;m.n=n;m.count=0
        c=m.maximum(True);assert c==int(label[1:])*(1 if label[0]=='M' else 2)+(label[0]=='S')
        print(f'PASS {label}: degree {n}, size {len(q)}, regular images {len(I)}, group-bearing {len(M)}, exact critical max {c}, {m.count} exact translator comparisons, wall {time.monotonic()-t:.3f}s',flush=True)

if __name__=='__main__':
    import sys
    generated_tests()
    if '--genius' in sys.argv:genius_small()
