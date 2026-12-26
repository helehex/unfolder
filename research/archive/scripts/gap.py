import networkx as nx, random, sys
exec(open('multi.py').read().split("states={1")[0])
def Dsets(G,r,budget=3*10**6):
    D={v:set() for v in G}; n=[0]
    def go(v,d,seen):
        n[0]+=1
        if n[0]>budget: raise OverflowError
        D[v].add(d)
        for w in G[v]:
            if w not in seen: seen.add(w); go(w,d+1,seen); seen.discard(w)
    go(r,0,{r}); return D
def gaps(D): return sum(bool(s) and s!=set(range(min(s),max(s)+1,2)) for s in D.values())
def check(name,G,r):
    try:
        a=gaps(Dsets(G,r)) if nx.is_bipartite(G) else None
        U=unfold(G,r)
        if len(U)>80: return None
        b=gaps(Dsets(U,(r,0)))
    except OverflowError: return None
    return name,a,b,len(U)
for n in (6,8,10): print(check("C%d"%n,nx.cycle_graph(n),0))
random.seed(1); tested=gin=gout=0; ex=None
for t in range(4000):
    n=random.randint(3,7); G=nx.gnp_random_graph(n,random.random(),seed=t)
    if not nx.is_connected(G): continue
    res=check(t,G,0)
    if not res: continue
    tested+=1
    if res[1]: gin+=1
    if res[2]:
        gout+=1
        if ex is None or len(G)<ex[0]: ex=(len(G),sorted(G.edges()),res)
print("tested",tested,"bipartite inputs with gaps",gin,"unfoldings with gaps",gout,ex)
