import sys, networkx as nx
def unfold(adj,root,D):
    """unfold, keeping only nodes of depth<=D. returns adj over ints, id of (root,1), pairs"""
    ids={}; A=[]
    def nid(p):
        if p not in ids: ids[p]=len(A); A.append(set())
        return ids[p]
    seen=set([root])
    def go(v,d,me):
        if d==D: return
        for w in [v]+list(adj[v]-{v}):
            c=nid((w,d+1)); A[me].add(c); A[c].add(me)
            if w not in seen:
                seen.add(w); go(w,d+1,c); seen.discard(w)
    go(root,0,nid((root,0)))
    return A, ids[(root,1)]
def ball(A,r,R):
    dist={r:0}; q=[r]
    for v in q:
        if dist[v]<R:
            for w in A[v]:
                if w not in dist: dist[w]=dist[v]+1;q.append(w)
    g=nx.Graph(); g.add_nodes_from((v,{'d':str(dist[v])}) for v in dist)
    g.add_edges_from((a,b) for a in dist for b in A[a] if b in dist)
    return g
def G(N,D):
    A,r=[set()],0
    for n in range(2,N+1):
        A,r=unfold(A,r,D+N-n+1)
    return A,r
for R in range(1,6):
    prev=None
    for N in range(2,12):
        A,r=G(N,R+1)
        b=ball(A,r,R)
        same=prev is not None and nx.is_isomorphic(b,prev,node_match=lambda x,y:x==y)
        print("R",R,"N",N,"nodes",b.number_of_nodes(),"edges",b.number_of_edges(),"root deg",b.degree(r),"same" if same else "",flush=True)
        prev=b
