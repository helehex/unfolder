import sys
src=open('grid.py').read(); exec(src[:src.index('HEAD=')])
sys.setrecursionlimit(10000)
adj,W,pos,arr,nc=build(11); n=len(adj)
dep=[W[i][1] for i in range(n)]; x,o=0,1
assert dep[o]==0 and adj[x]=={o}
# depth == graph distance from o
dist={o:0};q=[o]
for a in q:
    for b in adj[a]:
        if b not in dist: dist[b]=dist[a]+1;q.append(b)
assert all(dist[i]==dep[i] for i in range(n))
for d in range(1,11):
    S=set()
    def go(v,k,seen):
        if k==d-1: S.add(v); return
        for w in adj[v]:
            if w not in seen: go(w,k+1,seen|{w})
    go(x,0,{x})
    N=set().union(*(adj[v] for v in S))
    row=[i for i in range(n) if dep[i]==d]
    edges=sum(1 for a,b in arr if max(dep[a],dep[b])==d)
    assert all(dep[v]<=max(d-2,1 if d==1 else 0) for v in S)
    assert not (S&N) and {W[i][0] for i in row}==S|N
    assert len(row)==len(S)+len(N) and edges==sum(1+len(adj[v]) for v in S)
    geo={v for v in range(n) if (0 if v==x else dep[v]+1)==d-1}
    assert geo<=S
    print("row",d,"path length",d-1,"|S|",len(S),"shortest",len(geo),"detour",len(S-geo),"nodes",len(row),"edges",edges)
