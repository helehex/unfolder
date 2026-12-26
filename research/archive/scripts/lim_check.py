import networkx as nx, sys
sys.setrecursionlimit(10000)
def ball_unfold(adj,o,leaf,R):
    A={(o if False else (leaf,0)):set()}; seen_states=set()
    def go(v,d,seen):
        if d==R or (v,d,seen) in seen_states: return
        seen_states.add((v,d,seen))
        for w in adj[v]|{v}:
            A.setdefault((v,d),set()).add((w,d+1)); A.setdefault((w,d+1),set()).add((v,d))
            if w not in seen: go(w,d+1,seen|{w})
    go(leaf,0,frozenset([leaf])); return A
def norm(A):
    idx={x:i for i,x in enumerate(sorted(A,key=lambda x:(x[1],repr(x[0]))))}
    adj={idx[x]:{idx[y] for y in A[x]} for x in A}
    dep={idx[x]:x[1] for x in A}
    root=next(x for x in A if x[1]==0); o=idx[root]
    leaves=[idx[(root[0],1)]]
    return adj,dep,o,leaves
def nxg(adj,dep,o,leaf):
    g=nx.Graph([(a,b) for a in adj for b in adj[a]]); g.add_nodes_from(adj)
    for x in g: g.nodes[x]['m']=(dep[x],x==leaf)
    return g
# radius 1: origin with its stay
B=({0:{1,2},1:{0},2:{0}},{0:0,1:1,2:1},0,[1])
prev=None
for R in range(2,11):
    adj,dep,o,lv=B
    A=ball_unfold(adj,o,lv[0],R)
    C=norm(A); adj2,dep2,o2,lv2=C
    lay=[sum(1 for x in dep2 if dep2[x]==d) for d in range(R+1)]
    E=sum(map(len,adj2.values()))//2
    print("R",R,"nodes",len(adj2),"edges",E,"layers",lay,"origin deg",len(adj2[o2]),"leaves at origin",len(lv2),"maxdeg inside",max(len(adj2[x]) for x in adj2 if dep2[x]<R),flush=True)
    # restriction to radius R-1 equals previous ball
    sub={x:{y for y in adj2[x] if dep2[y]<R} for x in adj2 if dep2[x]<R}
    assert nx.is_isomorphic(nxg(sub,dep2,o2,lv2[0]),nxg(adj,dep,o,lv[0]),node_match=lambda p,q:p['m']==q['m'])
    B=C
    if len(adj2)>3000: break
