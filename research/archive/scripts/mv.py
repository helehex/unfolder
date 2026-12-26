import networkx as nx, collections
exec(open('multi.py').read().split("states={1")[0])
def dump(f,tag,G,r):
    V=list(G); I={v:i for i,v in enumerate(V)}
    f.write("%s %d %d\n"%(tag,len(V),I[r]))
    for v in V: f.write("%d %s\n"%(len(G[v])," ".join(str(I[w]) for w in G[v])))
G1=nx.Graph(); G1.add_node(('x',0))
states=[G1]; mx=0
with open('all.txt','w') as f:
    for k in range(1,6):
        nxt=[]; buckets=collections.defaultdict(list)
        for i,H in enumerate(states):
            for r,orb in orbits(H):
                dump(f,"G%d.%d"%(k,i),H,r)
                if k<5:
                    N=unfold(H,r); key=(len(N),N.number_of_edges(),tuple(sorted(d for _,d in N.degree())))
                    if not any(iso(N,M) for M in buckets[key]): buckets[key].append(N); nxt.append(N)
        print(k,len(states),"graphs, max nodes",max(map(len,states)),flush=True); states=nxt
# named moving histories
def word_next(G,r,letter): return unfold(G,r),(r,letter)
with open('named.txt','w') as f:
    for name,w in (("01w","0111111"),("0101w","0101010")):
        G=G1; r=('x',0)
        for k in range(1,6):
            dump(f,"%s.G%d"%(name,k),G,r)
            if k<5: G,r=word_next(G,r,int(w[k]))
# Phi (prepend) and iota (append) checks for 0^w and 01^w
for letter in (0,1):
    chain=[(G1,('x',0))]
    for k in range(1,5): chain.append(word_next(*chain[-1],letter))
    phi=[{('x',0):(('x',0),letter)}]
    for k in range(1,4):
        G,r=chain[k]; phi.append({(y,d):(phi[-1][y],d) for y,d in G})
    for k,p in enumerate(phi):
        (A,ra),(B,rb)=chain[k],chain[k+1]
        assert p[ra]==rb and len(set(p.values()))==len(A) and all(x in B for x in p.values()) and all(B.has_edge(p[a],p[b]) for a,b in A.edges())
        dA=nx.single_source_shortest_path_length(A,ra); dB=nx.single_source_shortest_path_length(B,rb)
        assert all(dA[x]==dB[p[x]] for x in A)
    print("Phi rooted isometric embedding ok, letter",letter)
