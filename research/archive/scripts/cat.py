import networkx as nx, collections
exec(open('multi.py').read().split("states={1")[0])
def walks(G,r):   # number of paths P and lassos L by (end, depth)
    P=collections.Counter(); L=collections.Counter()
    def go(v,d,seen):
        P[v,d]+=1
        for w in list(G[v])+[v]:
            if w in seen: L[w,d+1]+=1
            else: go(w,d+1,seen|{w})
    go(r,0,{r}); return P,L
G=nx.Graph(); G.add_node(('x',0)); r=('x',0)
for k in range(1,6):
    P,L=walks(G,r); U=unfold(G,r)
    D1={(r,0)}|{(w,d+1) for (v,d) in P for w in list(G[v])+[v]}
    assert set(U)==D1                                                  # nodes = D'
    for (w,d) in D1:                                                   # P+L = delta + z(I+A)P
        assert P[w,d]+L[w,d]==((w,d)==(r,0))+sum(P[u,d-1] for u in list(G[w])+[w])
    dist=nx.single_source_shortest_path_length(G,r)
    assert all(G.has_edge(a[0],b[0]) or a[0]==b[0] for a,b in U.edges())  # pi is a hom to G°
    assert all(U.has_edge((a,dist[a]),(b,dist[b])) for a,b in G.edges())  # iota is a hom
    print(k,len(G),G.number_of_edges(),"cycle rank",G.number_of_edges()-len(G)+1,"paths",sum(P.values()),"lassos",sum(L.values()))
    G=U; r=(r,0)
