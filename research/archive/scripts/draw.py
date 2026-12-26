import sys, collections
sys.setrecursionlimit(10000)
def step(labs,adj,arr,root,D):
    ids={};A=[];P=[]
    def nid(p):
        if p not in ids: ids[p]=len(A);A.append(set());P.append(p)
        return ids[p]
    seen={root}
    def go(v,d,me):
        if d==D: return
        for w in [v]+sorted(adj[v]-{v}):
            c=nid((w,d+1));A[me].add(c);A[c].add(me)
            if w not in seen: seen.add(w);go(w,d+1,c);seen.discard(w)
    go(root,0,nid((root,0)))
    L=[labs[v]+str(d) for v,d in P]
    new=set()
    for a in range(len(A)):
        for b in A[a]:
            (va,da),(vb,db)=P[a],P[b]
            if (va==vb and da<db) or (va!=vb and (va,vb) in arr): new.add((a,b))
    assert len(new)==sum(map(len,A))//2
    return L,A,new,ids[(root,1)]
def ball(N,R):
    labs,adj,arr,r=[''],[set()],set(),0
    for n in range(2,N+1): labs,adj,arr,r=step(labs,adj,arr,r,R+1+N-n)
    dist={r:0};q=[r]
    for v in q:
        if dist[v]<R:
            for w in adj[v]:
                if w not in dist: dist[w]=dist[v]+1;q.append(w)
    k=min(len(labs[v])-len(labs[v].lstrip('1')) for v in dist)
    name={v:labs[v][k:] for v in dist}
    assert len(set(name.values()))==len(name)
    return {name[v]:dist[v] for v in dist},{(name[a],name[b]) for a,b in arr if a in dist and b in dist}
R=6
def norm(N):
    n,e=ball(N,R)
    k=min(len(x)-len(x.lstrip('1')) for x in n)
    return n,e
a,b,c=norm(8),norm(9),norm(10)
# strip extra leading 1s so different step counts can be compared
def trim(g):
    n,e=g
    while all(x.startswith('1') for x in n):
        n={x[1:]:d for x,d in n.items()};e={(p[1:],q[1:]) for p,q in e}
    return n,e
print("labels+arrows stable:",trim(a)==trim(b)==trim(c))
nodes,E=trim(a)
print(len(nodes),len(E),sorted(nodes.items(),key=lambda t:(t[1],t[0])))
# layered layout, barycentre ordering
nb=collections.defaultdict(set)
for p,q in E: nb[p].add(q);nb[q].add(p)
assert all(abs(nodes[p]-nodes[q])==1 for p,q in E)
rows=[sorted(n for n in nodes if nodes[n]==d) for d in range(R+1)]
x={n:i-(len(r)-1)/2 for r in rows for i,n in enumerate(r)}
def cross():
    es=[((nodes[p],p,q) if nodes[p]<nodes[q] else (nodes[q],q,p)) for p,q in E]
    return sum((x[a]-x[c])*(x[b]-x[d])<0 for i,(l,a,b) in enumerate(es) for m,c,d in es[:i] if l==m)
best=(cross(),dict(x))
for it in range(60):
    for d in (range(1,R+1) if it%2==0 else range(R-1,-1,-1)):
        other=d-1 if it%2==0 else d+1
        def key(n):
            v=[x[m] for m in nb[n] if nodes[m]==other]
            return sum(v)/len(v) if v else x[n]
        rows[d].sort(key=key)
        for i,n in enumerate(rows[d]): x[n]=i-(len(rows[d])-1)/2
    if cross()<best[0]: best=(cross(),dict(x))
x=best[1];print("crossings",best[0])
ids={n:f"n{i}" for i,n in enumerate(sorted(nodes))}
T=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
r"\begin{tikzpicture}[draw=neutral,text=neutral,semithick,>={Stealth[length=2mm,width=1.5mm]},x=13mm,y=-19mm,v/.style={draw,circle,minimum size=10mm,inner sep=0pt,font=\ttfamily\tiny}]"]
T+=[rf"  \node[v{',very thick' if d==0 else ''}] ({ids[n]}) at ({x[n]},{d}) {{..{n}}};" for n,d in sorted(nodes.items(),key=lambda t:t[1])]
T+=[rf"  \draw[->] ({ids[p]}) -- ({ids[q]});" for p,q in sorted(E)]
T+=[rf"  \node at ({x[n]},{R+0.45}) {{$\vdots$}};" for n in rows[R]]
T+=[r"\end{tikzpicture}",r"\end{document}"]
open('A376148_limit.tex','w').write('\n'.join(T)+'\n')
