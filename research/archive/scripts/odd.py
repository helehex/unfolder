exec(open('space.py').read().split("# proofs check")[0])
from networkx.generators.atlas import graph_atlas_g
for G in graph_atlas_g()[1:]:
    if nx.is_connected(G) and nx.is_bipartite(G):
        for r in G:
            U=unfold(G,r); D=nx.single_source_shortest_path_length(G,r)
            assert all(U.degree(x)==1 for x in U if (x[1]-D[x[0]])%2)
print("odd delay => leaf: ok")
