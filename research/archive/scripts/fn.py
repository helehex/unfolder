import itertools, networkx as nx
from networkx.algorithms.isomorphism import GraphMatcher
exec(open('multi.py').read().split("states={1")[0])
def paths(G,r):
    D={v:set() for v in G}
    def go(v,d,seen):
        D[v].add(d)
        for w in G[v]:
            if w not in seen: go(w,d+1,seen|{w})
    go(r,0,{r}); return D
def functional(G,r):   # union of rho-orbits over all choice functions
    V=list(G); E=set()
    for ch in itertools.product(*[[v]+list(G[v]) for v in V]):
        f=dict(zip(V,ch)); v=r; seen=set(); d=0
        while v not in seen:
            seen.add(v); E.add(frozenset(((v,d),(f[v],d+1)))); v=f[v]; d+=1
    return E
G=nx.Graph(); G.add_node(('x',0)); r=('x',0); auts=[]
def aut(H,o,cap=10**6):
    A=H.copy(); nx.set_node_attributes(A,{x:x==o for x in A},'o')
    return sum(1 for _ in itertools.islice(GraphMatcher(A,A,node_match=lambda p,q:p['o']==q['o']).isomorphisms_iter(),cap))
for k in range(1,6):
    U=unfold(G,r); D=paths(G,r)
    assert U.number_of_edges()==sum(len(D[u])*(G.degree(u)+1) for u in G)
    if len(G)<=12: assert functional(G,r)=={frozenset(e) for e in U.edges()}
    print("G%d"%k,len(G),G.number_of_edges(),"aut fixing root",aut(G,r),"orbits",len(orbits(G)),"-> next edges",U.number_of_edges(),flush=True)
    G=U; r=(r,0)

print("--- twins")
import math, collections
G=nx.Graph(); G.add_node(('x',0)); r=('x',0)
for k in range(1,6):
    cl=collections.defaultdict(list)
    for x in G: cl[frozenset(G[x])].append(x)
    tw=[c for c in cl.values() if len(c)>1]
    D=nx.single_source_shortest_path_length(G,r)
    print(k,"twin swaps give",math.prod(math.factorial(len(c)) for c in tw),"classes (depth):",[[D[x] for x in c] for c in tw])
    G=unfold(G,r); r=(r,0)
