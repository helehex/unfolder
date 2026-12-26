import itertools, networkx as nx, sys, collections
sys.setrecursionlimit(20000)
def unfold(g,r):
    # nodes (v,d); edge (v,d)-(w,d+1) iff v in S(d), w in N[v]
    A={}
    def go(v,d,seen):
        a=(v,d); A.setdefault(a,set())
        for w in list(g[v])+[v]:
            b=(w,d+1); A[a].add(b); A.setdefault(b,set()).add(a)
            if w not in seen: seen.add(w); go(w,d+1,seen); seen.discard(w)
    go(r,0,{r}); H=nx.Graph()
    for a in A:
        H.add_node(a)
        for b in A[a]: H.add_edge(a,b)
    return H
def iso(a,b): return nx.is_isomorphic(a,b)
def orbits(H):
    reps=[]
    for v in sorted(H,key=lambda p:(p[1],str(p))):
        a=H.copy(); nx.set_node_attributes(a,{x:int(x==v) for x in a},'m')
        for o in reps:
            if nx.is_isomorphic(a,o[1],node_match=lambda p,q:p['m']==q['m']): o[2].append(v); break
        else: reps.append([v,a,[v]])
    return [(o[0],o[2]) for o in reps]
def stats(H):
    par={x:[y for y in H[x] if y[1]==x[1]-1] for x in H}
    hist={}
    for x in sorted(H,key=lambda p:p[1]): hist[x]=sum(hist[y] for y in par[x]) or 1
    dl=collections.Counter(x[1]-x[0][1] if isinstance(x[0],tuple) else x[1] for x in H)
    return dict(n=len(H),e=H.number_of_edges(),c=H.number_of_edges()-len(H)+1,depth=max(x[1] for x in H),
      orn=sum(len(p)>1 for p in par.values()),maxp=max(map(len,par.values())),hist=max(hist.values()),
      delays=sorted(dl.items()),dmax=max(dl))
G1=nx.Graph(); G1.add_node(('x',0))
G2=unfold(G1,('x',0))
states={1:[G1],2:[G2]}; trans=[]
for k in (2,3,4):
    states[k+1]=[]
    for i,H in enumerate(states[k]):
        for r,orb in orbits(H):
            N=unfold(H,r)
            for j,S in enumerate(states[k+1]):
                if iso(N,S): break
            else: j=len(states[k+1]); states[k+1].append(N)
            trans.append((k,i,r,len(orb),j,N))
    print("level",k+1,"distinct graphs",len(states[k+1]))
for k,i,r,m,j,N in trans:
    s=stats(N); print(k,i,'->',j,'root',r if k<4 else (r[1]),'orbit',m,{a:s[a] for a in ('n','c','depth','orn','maxp','hist','dmax')})
