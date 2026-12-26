def unfold(adj,root):
    nodes={(root,0)};edges=set()
    def go(v,d,seen,prev):
        for w in [v]+sorted(adj[v]-{v}):
            a,b=(v,d),(w,d+1); nodes.add(b); edges.add((a,b))
            if w not in seen: go(w,d+1,seen|{w},a)
    go(root,0,{root},None)
    new={p:p[0]+str(p[1]) for p in nodes}
    assert len(set(new.values()))==len(nodes)
    A={l:set() for l in new.values()}
    for a,b in edges: A[new[a]].add(new[b]);A[new[b]].add(new[a])
    return A,new[(root,0)]
G=[({'dot':set()},'dot')]
for i in range(5): G.append(unfold(*G[-1]))
for i,(A,r) in enumerate(G):
    E={tuple(sorted((a,b))) for a in A for b in A[a]}
    print(i+1,len(A),len(E))
    if i<4: print(sorted(E))
