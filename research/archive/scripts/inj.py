exec(open('merge.py').read().split("G=nx.Graph(); G.add_node(0)")[0])
# is (G,root) recoverable from the unfolding? all small connected bipartite graphs
from networkx.generators.atlas import graph_atlas_g
table=collections.defaultdict(list); n=0
for G in graph_atlas_g()[1:]:
    if nx.is_connected(G) and nx.is_bipartite(G):
        for r in roots(G):
            N=unfold(G,r); table[h(N)].append((G,r,N)); n+=1
coll=0
for L in table.values():
    for a,b in itertools.combinations(L,2):
        if nx.is_isomorphic(a[2],b[2]): coll+=1; print(a[0].edges(),a[1],b[0].edges(),b[1])
print("pairs (G,r):",n,"collisions:",coll)
