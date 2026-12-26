import sys
sys.setrecursionlimit(20000)
def unfold(adj,root,D=10**9):
    A={}
    def go(v,d,seen):
        a=v+(d,); A.setdefault(a,set())
        if d==D: return
        for w in adj[v]|{v}:
            b=w+(d+1,); A[a].add(b); A.setdefault(b,set()).add(a)
            if w not in seen: go(w,d+1,seen|{w})
    go(root,0,{root}); return A
G={1:{(0,):set()}}; root={1:(0,)}; arr={1:set()}
for k in range(2,7):
    G[k]=unfold(G[k-1],root[k-1]); root[k]=root[k-1]+(0,)
    new=set()
    for a in G[k]:
        for b in G[k][a]:
            if b[-1]!=a[-1]+1: continue
            v,w=a[:-1],b[:-1]
            if v==w or (v,w) in arr[k-1]: new.add((a,b))
            else: assert (w,v) in arr[k-1]; new.add((b,a))
    arr[k]=new
    # 1) lattice: each edge changes a suffix of coordinates by +-1; the arrow raises the first changed one
    for a,b in new:
        diff=[y-x for x,y in zip(a,b)]; j=next(i for i,x in enumerate(diff) if x)
        assert diff[j]==1 and all(abs(x)==1 for x in diff[j:])
    # 2) cone, 3) shadow
    assert all(list(p)==sorted(p) for p in G[k])
    assert {p[:-1] for p in G[k]}==set(G[k-1])
    sh={frozenset((a[:-1],b[:-1])) for a,b in new if a[:-1]!=b[:-1]}
    assert sh=={frozenset((a,b)) for a in G[k-1] for b in G[k-1][a]}
    rows=[sum(1 for p in G[k] if p[-1]==d) for d in range(max(p[-1] for p in G[k])+1)]
    print("G",k,len(G[k]),len(new),"rows",rows)
# 4) causal grid: rows<=D of level k need rows<=D of level k-1, and D-1 is not enough
cut=lambda g,D:{p:{q for q in g[p] if q[-1]<=D} for p in g if p[-1]<=D}
for k in range(3,7):
    top=max(p[-1] for p in G[k]); need=[]
    for D in range(1,top+1):
        want=cut(G[k],D)
        assert unfold(cut(G[k-1],D),root[k-1],D)==want
        need.append(unfold(cut(G[k-1],D-1),root[k-1],D)==want)
    print("level",k,"depths where D-1 rows of the previous level would suffice:",[i+1 for i,x in enumerate(need) if x])
# 5) lag: rows of the previous level needed for radius R around the next root
def dist(g,r):
    d={r:0};q=[r]
    for a in q:
        for b in g[a]:
            if b not in d:d[b]=d[a]+1;q.append(b)
    return d
for n in (0,1,2):
    g=G[5]; r=G[4] and root[4]+(n,)
    if r in g:
        d=dist(g,r); print("root row",n,"max old row within radius R:",[max(p[-1] for p in g if d[p]<=R) for R in range(6)])
print("--- figures")
def sizes(r):
    g=unfold(G[3],r); e=sum(map(len,g.values()))//2
    return len(g),e
four=[(''.join(map(str,r)),sizes(r)) for r in sorted(G[3])]
print("choices of G3 root:",four)
HEAD=r"""\documentclass[tikz,border=6pt]{standalone}
\usetikzlibrary{arrows.meta}
\definecolor{g}{HTML}{808080}\definecolor{c2}{HTML}{1F77D0}\definecolor{c3}{HTML}{E8710A}\definecolor{c4}{HTML}{8E44AD}
\begin{document}
"""
def save(name,body): open(name+'.tex','w').write(HEAD+body+"\n\\end{document}\n")
# A: causal grid
rows={k:[sum(1 for p in G[k] if p[-1]==d) for d in range(max(p[-1] for p in G[k])+1)] for k in G if k>1}; rows[1]=[1]
T=[r"\begin{tikzpicture}[x=26mm,y=-13mm,color=g,>={Stealth[length=2mm]},e/.style={draw,rounded corners,minimum width=13mm,minimum height=7mm,font=\small}]"]
cols=["c2","c3","c4"]
for k in range(1,7):
    T.append(rf"\node at ({k},-1) {{$G_{k}$}};")
    for d in range(min(len(rows[k]),9)):
        T.append(rf"\node[e,draw={cols[(k+d)%3]},text={cols[(k+d)%3]},line width=1pt] (a{k}-{d}) at ({k},{d}) {{{rows[k][d]}}};")
        if d: T.append(rf"\draw[->] (a{k}-{d-1}) -- (a{k}-{d});")
        if k>1 and d<len(rows[k-1]): T.append(rf"\draw[->] (a{k-1}-{d}) -- (a{k}-{d});")
    if len(rows[k])>9: T.append(rf"\node at ({k},9) {{$\vdots$ to row {len(rows[k])-1}}};")
T+=[r"\node[rotate=90] at (0.3,4) {minor step (depth $D$) $\rightarrow$ later};",r"\node at (3.5,-1.7) {major step $k$ $\rightarrow$};",r"\end{tikzpicture}"]
save('A376148_causal','\n'.join(T))
# B: lattice pictures, edges coloured by the level at which they were born
birth=lambda a,b:2+next(i for i,(x,y) in enumerate(zip(a[1:],b[1:])) if x!=y)
lab=lambda p:''.join(map(str,p))
T=[r"\begin{tikzpicture}[color=g,>={Stealth[length=2mm]},n/.style={circle,fill=white,draw=g,inner sep=1pt,font=\ttfamily\scriptsize}]",
   r"\begin{scope}[x=22mm,y=-20mm]",r"\node at (0.5,-0.7) {$G_3$ in the $(d_2,d_3)$ plane};"]
for x in (0,1): T.append(rf"\draw[g!30] ({x},0) -- ({x},2); \node at ({x},-0.35) {{$d_2={x}$}};")
for y in (0,1,2): T.append(rf"\draw[g!30] (0,{y}) -- (1,{y}); \node at (-0.55,{y}) {{$d_3={y}$}};")
for p in G[3]: T.append(rf"\node[n] (p{lab(p)}) at ({p[1]},{p[2]}) {{{lab(p)}}};")
for a,b in sorted(arr[3]): T.append(rf"\draw[->,c{birth(a,b)},line width=1.2pt] (p{lab(a)}) -- (p{lab(b)});")
T.append(r"\end{scope}")
# oblique 3D: d2 to the right-down, d3 to the right, d4 downward
def P(a,b,c): return (7+2.8*b+1.25*a, -(1.55*c)-(2.8*a)+0.6)
T.append(r"\node at (10.2,1.9) {$G_4$ in $(d_2,d_3,d_4)$, with its shadow $G_3$ on the floor};")
for a in (0,1):
    for b in range(3):
        x1,y1=P(a,b,0);x2,y2=P(a,b,4); T.append(rf"\draw[g!25] ({x1:.2f},{y1:.2f}) -- ({x2:.2f},{y2:.2f});")
for p in G[3]:
    x,y=P(p[1],p[2],4); T.append(rf"\node[n,dashed] (s{lab(p)}) at ({x:.2f},{y:.2f}) {{{lab(p)}}};")
for a,b in sorted(arr[3]): T.append(rf"\draw[->,dashed,c{birth(a,b)}] (s{lab(a)}) -- (s{lab(b)});")
for p in G[4]:
    x,y=P(p[1],p[2],p[3]); T.append(rf"\node[n] (q{lab(p)}) at ({x:.2f},{y:.2f}) {{{lab(p)}}};")
for a,b in sorted(arr[4]): T.append(rf"\draw[->,c{birth(a,b)},line width=1.2pt] (q{lab(a)}) -- (q{lab(b)});")
for d in range(4): T.append(rf"\node at (6,{P(0,0,d)[1]:.2f}) {{$d_4={d}$}};")
T+=[r"\node[c2] at (8,-10.1) {born in $G_2$};",r"\node[c3] at (11,-10.1) {born in $G_3$};",r"\node[c4] at (14,-10.1) {born in $G_4$};",r"\end{tikzpicture}"]
save('A376148_lattice','\n'.join(T))
# C: root choices
T=[r"\begin{tikzpicture}[color=g,>={Stealth[length=2mm]},b/.style={draw,rounded corners,align=center,font=\small,inner sep=5pt}]",
 r"\node[b] (a) at (0,0) {$G_1$\\1 node};",r"\node[b] (b) at (3,0) {$G_2$\\2 nodes};",r"\node[b] (c) at (6,0) {$G_3$\\5 nodes};",
 r"\draw[->] (a)--(b);",r"\draw[->] (b)--node[above,font=\scriptsize]{either end}(c);"]
orbit=[((0,0,0),'000',"original"),((0,0,1),'001',""),((0,1,1),'011',""),((0,1,2),'012',"or 002")]
for i,(r,name,note) in enumerate(orbit):
    n,e=sizes(r); y=3.3-2.2*i
    T.append(rf"\node[b{',draw=c3,text=c3' if note=='original' else ''}] (d{i}) at (11,{y}) {{$G_4$: {n} nodes, {e} edges}};")
    T.append(rf"\draw[->] (c.east) -- node[above,sloped,font=\scriptsize]{{root {name}{(' '+note) if note=='or 002' else ''}}} (d{i}.west);")
T.append(r"\end{tikzpicture}")
save('A376148_roots','\n'.join(T))
