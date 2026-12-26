exec(open('base.py').read().split("G={1:")[0])
import collections
lab=lambda p:''.join(map(str,p))
roots={1:(0,),2:(0,0),3:(0,0,2)}
G={1:{(0,):set()}}; arr={1:set()}; pos={1:{(0,):(0,0)}}
for k in (2,3,4):
    G[k]=unfold(G[k-1],roots[k-1]); arr[k]=set()
    order=sorted(G[k-1],key=lambda p:(pos[k-1][p][1],pos[k-1][p][0])); col={v:i for i,v in enumerate(order)}
    pos[k]={p:(col[p[:-1]],p[-1]) for p in G[k]}
    for a in G[k]:
        for b in G[k][a]:
            if b[-1]!=a[-1]+1: continue
            v,w=a[:-1],b[:-1]
            arr[k].add((a,b) if v==w or (v,w) in arr[k-1] else (b,a))
def dist(g,r):
    D={r:0};q=[r]
    for x in q:
        for y in g[x]:
            if y not in D: D[y]=D[x]+1;q.append(y)
    return D
und=lambda a,b:frozenset((a,b))
E=lambda g:{und(a,b) for a in g for b in g[a]}
copy={};again={}
for k in (2,3,4):
    H=G[k-1]; r=roots[k-1]; D=dist(H,r)
    N={v+(D[v],) for v in H}
    copy[k]={e for e in E(G[k]) if e<=N}
    assert len(N)==len(H) and len(copy[k])==len(E(H))
# second appearance: unfold the part of G_(k-1) that looks like G_(k-2), from the chosen root
for k,part in ((3,{(0,0):set()}),(4,{(0,0,2):{(0,1,1)},(0,1,1):{(0,0,2)}})):
    U=unfold(part,roots[k-1]); again[k]=E(U)
    assert again[k]<=E(G[k]) and len(U)==len(G[k-1])
    import networkx as nx
    assert nx.is_isomorphic(nx.Graph(U),nx.Graph([(a,b) for a in G[k-1] for b in G[k-1][a]]))
for k in (1,2,3,4):
    g=G[k]; e=len(E(g))
    print("G",k,len(g),e,"cycle rank",e-len(g)+1, "nodes",sorted(map(lab,g)))
    if k in again: print(" copy",[sorted(map(lab,x)) for x in copy[k]],"\n again",[sorted(map(lab,x)) for x in again[k]],"\n shared",len(copy[k]&again[k]))
T=[r"""\documentclass[tikz,border=6pt]{standalone}
\usetikzlibrary{arrows.meta}
\definecolor{g}{HTML}{808080}\definecolor{c2}{HTML}{1F77D0}\definecolor{c3}{HTML}{E8710A}\definecolor{c4}{HTML}{8E44AD}
\begin{document}
\begin{tikzpicture}[draw=g,text=g,>={Stealth[length=2mm,width=1.5mm]},v/.style={draw=g,circle,minimum size=10mm,inner sep=0pt,font=\ttfamily\scriptsize}]"""]
x0=0; y0=0
for k in (1,2,3,4):
    P=pos[k]; par={p:sum(q[-1]==p[-1]-1 for q in G[k][p]) for p in G[k]}
    w=1.5*max(c for c,d in P.values())
    for p in G[k]:
        x,y=x0+1.5*P[p][0],y0-1.6*P[p][1]
        thick=',line width=2pt' if p==roots.get(k) else ''
        T.append(rf"\node[v{thick}] (k{k}-{lab(p)}) at ({x:.2f},{y:.2f}) {{{lab(p)}}};")
        if par[p]>1: T.append(rf"\draw[c4,line width=0.9pt] ({x:.2f},{y:.2f}) circle(0.62);")
    for a,b in sorted((a,b) for a in G[k] for b in G[k][a] if b[-1]==a[-1]+1):
        e=und(a,b); c=e in copy.get(k,()); d=e in again.get(k,())
        st='c3,line width=1.3pt' if c else 'c2,line width=1.3pt' if d else 'dashed'
        T.append(rf"\draw[->,{st}] (k{k}-{lab(a)}) -- (k{k}-{lab(b)});")
        if c and d: T.append(rf"\draw[c2,line width=1.3pt,dash pattern=on 5pt off 5pt] (k{k}-{lab(a)}) -- (k{k}-{lab(b)});")
    T.append(rf"\node[font=\large] at (-1.7,{y0:.2f}) {{$G_{k}$}};")
    y0-=1.6*max(d for c,d in P.values())+2.0
for i,(style,txt) in enumerate((('c3,line width=1.3pt','previous graph (shortest paths)'),('c2,line width=1.3pt','previous graph again (replayed)'))):
    T.append(r"\draw[%s] (3.4,%.2f)--(4.1,%.2f); \node[anchor=west] at (4.2,%.2f) {%s};"%(style,-i*0.8,-i*0.8,-i*0.8,txt))
T.append(r"\draw[line width=2pt] (3.75,-1.6) circle(0.22); \node[anchor=west] at (4.2,-1.6) {chosen root};")
T.append(r"\draw[c4,line width=0.9pt] (3.75,-2.4) circle(0.22); \node[anchor=west] at (4.2,-2.4) {merge};")
open('A376148_seq_002.tex','w').write('\n'.join(T)+"\n\\end{tikzpicture}\n\\end{document}\n")
