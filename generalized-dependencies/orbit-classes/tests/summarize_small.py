import csv,sys,statistics,collections
rows=list(csv.DictReader(open(sys.argv[1])));groups=collections.defaultdict(list)
for r in rows:groups[(r['case'],r['mode'],r['backend'])].append(r)
for (c,m,b),rs in sorted(groups.items()):
    print(c,m,b,'runs',len(rs),'median CPU ms',statistics.median(int(r['cpu_ms']) for r in rs),'chain',[(r['lower'],r['chain_upper']) for r in rs])
expected=4*4*2
assert len(groups)==expected, f'Missing benchmark combinations: {len(groups)}/{expected}'
for c,m,b in groups:
    vals={r['lower'] for key,rs in groups.items() if key[:2]==(c,m) for r in rs}
    assert len(vals)==1 and all(r['chain_exact']=='true' for key,rs in groups.items() if key[:2]==(c,m) for r in rs), (c,m,vals)
assert all(len(v)==int(sys.argv[2]) for v in groups.values()), 'Missing repetitions'
print('SMALL BENCHMARK COMPARISONS PASSED')
