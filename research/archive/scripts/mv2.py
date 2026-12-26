import networkx as nx
exec(open('mv.py').read().split("G1=nx.Graph()")[0])
G=nx.Graph(); G.add_node(('x',0)); r=('x',0)
with open('w.txt','w') as f:
    for k in range(1,7):
        if k==6: dump(f,"01w.G6",G,r)
        print("01^w G%d nodes %d edges %d maxdepth %d"%(k,len(G),G.number_of_edges(),max(x[1] for x in G) if k>1 else 0))
        if k<6: G,r=unfold(G,r),(r,1)
dist=nx.single_source_shortest_path_length(G,r)
assert all(dist[x]==(0 if x==r else x[1]+1) for x in G); print("e = last letter + 1 ok on G6")
