import networkx as nx
exec(open('multi.py').read().split("states={1")[0])
G=nx.Graph(); G.add_node(('x',0)); r=('x',0)
for k in range(1,6): G=unfold(G,r); r=(r,0)
V=list(G); I={v:i for i,v in enumerate(V)}
dist=nx.single_source_shortest_path_length(G,r)
with open('g6.txt','w') as f:
    f.write("%d %d\n"%(len(V),I[r]))
    for v in V: f.write("%d %d %s\n"%(dist[v],len(G[v])," ".join(str(I[w]) for w in G[v])))
e=sum(dist[v]%2==0 for v in V)
print(len(V),G.number_of_edges(),"max dist",max(dist.values()),"even/odd",e,len(V)-e)
