exec(open('base.py').read())
def und(a,b): return frozenset((a,b))
pos={1:{(0,):(0,0)}}
for k in range(2,6):
    order=sorted(G[k-1],key=lambda p:(pos[k-1][p][1],pos[k-1][p][0])); col={v:i for i,v in enumerate(order)}
    pos[k]={p:(col[p[:-1]],p[-1]) for p in G[k]}
def dist(g,r):
    D={r:0};q=[r]
    for x in q:
        for y in g[x]:
            if y not in D: D[y]=D[x]+1;q.append(y)
    return D
copy={1:set()}
for k in range(2,6):
    D=dist(G[k-1],(0,)*(k-1)); N={v+(D[v],) for v in G[k-1]}
    copy[k]={und(a,b) for a in G[k] for b in G[k][a] if a in N and b in N}
    assert len(copy[k])==sum(map(len,G[k-1].values()))//2
    print(k,len(G[k]),sum(map(len,G[k].values()))//2,max(p[-1] for p in G[k]))
T=[r"""\documentclass[tikz,border=6pt]{standalone}
\usetikzlibrary{arrows.meta}
\definecolor{g}{HTML}{808080}\definecolor{c3}{HTML}{E8710A}
\begin{document}
\begin{tikzpicture}[draw=g,text=g,>={Stealth[length=2mm,width=1.5mm]},v/.style={draw=g,circle,minimum size=9mm,inner sep=0pt,font=\ttfamily\scriptsize},dot/.style={fill=g,circle,minimum size=2.6mm,inner sep=0pt},every label/.style={text=g}]"""]
def panel(k,x0,y0,sx,sy):
    root=(0,)*k; P=pos[k]
    for p in G[k]:
        x,y=x0+sx*P[p][0],y0-sy*P[p][1]; n='k%d-%s'%(k,lab(p))
        if k<5:
            thick=',line width=2.2pt' if p==root else ''
            T.append(r"\node[v%s] (%s) at (%.2f,%.2f) {%s};"%(thick,n,x,y,lab(p)))
        else:
            T.append(r"\node[dot] (%s) at (%.2f,%.2f) {};"%(n,x,y))
            if p==root: T.append(r"\draw[line width=2.2pt] (%.2f,%.2f) circle(0.27);"%(x,y))
    for a,b in sorted((a,b) for a in G[k] for b in G[k][a] if b[-1]==a[-1]+1):
        st='c3,line width=1.6pt' if und(a,b) in copy[k] else 'line width=0.5pt'
        T.append(r"\draw[->,%s] (k%d-%s)--(k%d-%s);"%(st,k,lab(a),k,lab(b)))
    T.append(r"\node[font=\large] at (%.2f,%.2f) {$G_%d$};"%(x0-1.6,y0,k))
y=0
for k in (1,2,3,4):
    panel(k,0,y,1.35,1.3); y-=1.3*max(d for c,d in pos[k].values())+1.7
T.append(r"\draw[c3,line width=1.6pt] (4,0)--(4.8,0); \node[anchor=west] at (4.9,0) {copy of the previous graph};")
T.append(r"\draw[line width=2.2pt] (4.4,-0.9) circle(0.22); \node[anchor=west] at (4.9,-0.9) {next root};")
open('A376148_stationary.tex','w').write('\n'.join(T)+"\n\\end{tikzpicture}\n\\end{document}\n")
