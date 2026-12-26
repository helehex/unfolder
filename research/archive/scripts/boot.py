import sys,time
sys.setrecursionlimit(10000)
BUDGET=60_000_000                       # hard cap on path-search steps
adj=[{1},{0}]; layer=[[0],[1]]          # root and its one neighbour
W={0:(0,1),1:(0,0)}                   # vertex i of G is the pair (w, depth)
steps=0
for n in range(1,15):
    S=set(); seen={0}
    def go(v,d):
        global steps
        steps+=1
        if steps>BUDGET: raise SystemExit(f"stopped: budget hit at layer {n+1}")
        if d==n-1: S.add(v); return
        for w in adj[v]:
            if w not in seen: seen.add(w);go(w,d+1);seen.discard(w)
    go(0,0)
    if n==1:
        new={(1,1)}                     # only (a,1); (root,1) is the root itself
    else:
        new={(w,n) for v in S for w in adj[v]|{v}}
    # parents of (w,n): (v,n-1) with v in S and w in N[v]
    prev={W[i]:i for i in layer[n]}
    layer.append([])
    for w,_ in sorted(new):
        i=len(adj);adj.append(set());W[i]=(w,n);layer[n+1].append(i)
    for i in layer[n+1]:
        w=W[i][0]
        for v in (adj[w]|{w}):
            if v in S and (v,n-1) in prev:
                p=prev[(v,n-1)];adj[p].add(i);adj[i].add(p)
    geo=len(layer[n-1])
    print(f"distance {n+1}: {len(layer[n+1])} nodes, detour endpoints {len(S)-geo}, total nodes {len(adj)}, steps {steps}, {time.process_time():.1f}s",flush=True)
