import networkx as nx, collections
exec(open('multi.py').read().split("states={1")[0])
def Dsets(G,r):
    D={v:set() for v in G}
    def go(v,d,seen):
        D[v].add(d)
        for w in G[v]:
            if w not in seen: seen.add(w); go(w,d+1,seen); seen.discard(w)
    go(r,0,{r}); return D
def word(x):
    w=[]
    while isinstance(x[0],tuple): w.append(x[1]); x=x[0]
    return '.'.join(map(str,[0]+w[::-1]))
G=nx.Graph(); G.add_node(('x',0)); r=('x',0)
for k in range(1,6):
    D=Dsets(G,r); dist={v:(v[1] if k>1 else 0) for v in G}
    gap=[v for v in G if D[v]!=set(range(min(D[v]),max(D[v])+1,2))]
    print("G%d n=%d maxdist=%d longest=%d gaps=%d"%(k,len(G),max(dist.values()),max(max(s) for s in D.values()),len(gap)))
    Dp={x:({0} if x==r else set())|{d+1 for u in list(G[x])+[x] for d in D[u]} for x in G}
    bad=sum(Dp[x]!=set(range(min(Dp[x]),max(Dp[x])+1)) for x in G)
    print("  D' not an interval:",bad, " next node count",sum(map(len,Dp.values())))
    if k<5:
        for v in sorted(G,key=lambda v:(v[1],str(v))): print("   ",word(v),"D",sorted(D[v]),"D'",sorted(Dp[v]))
    else:
        c=collections.Counter((dist[v],max(D[v])) for v in G); print("   (dist,max) counts",sorted(c.items()))
        for v in gap[:8]: print("  gap",word(v),sorted(D[v]))
    last=(G,r,D,Dp)
    G=unfold(G,r); r=(r,0)
