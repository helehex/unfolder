exec(open('gap.py').read().split("for n in (6,8,10)")[0])
import time
t0=time.time(); tested=bad=0; best=None; seenG=[]
for t in range(20000):
    if time.time()-t0>150: break
    rg=random.Random(t); n=rg.randint(4,8)
    G=nx.gnp_random_graph(n,rg.uniform(.25,.6),seed=t)
    if not nx.is_connected(G) or not nx.is_bipartite(G): continue
    try:
        if gaps(Dsets(G,0)): continue
        U=unfold(G,0)
        if len(U)>45: continue
        b=gaps(Dsets(U,(0,0),300000))
    except OverflowError: continue
    tested+=1
    if b:
        bad+=1
        if best is None or len(G)<best[0]: best=(len(G),sorted(G.edges()),b,len(U))
print("gap-free bipartite inputs tested",tested,"unfoldings with gaps",bad,best)
