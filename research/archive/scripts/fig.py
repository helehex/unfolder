exec(open('base.py').read())
HEAD=r"""\documentclass[tikz,border=6pt]{standalone}
\usetikzlibrary{arrows.meta,backgrounds,calc}
\definecolor{g}{HTML}{808080}\definecolor{c2}{HTML}{1F77D0}\definecolor{c3}{HTML}{E8710A}\definecolor{c4}{HTML}{8E44AD}
\begin{document}
\begin{tikzpicture}[draw=g,text=g,>={Stealth[length=2mm,width=1.5mm]},v/.style={draw=g,circle,minimum size=10mm,inner sep=0pt,font=\ttfamily\scriptsize}]
"""
def save(name,T): open(name+'.tex','w').write(HEAD+'\n'.join(T)+"\n\\end{tikzpicture}\n\\end{document}\n")
def clearance(P,E):
    m=1e9
    for i,a in enumerate(P):
        for b in P:
            if a<b: m=min(m,math.dist(P[a],P[b])-0.5)
    for a,b in E:
        (x1,y1),(x2,y2)=P[a],P[b]; L=(x2-x1)**2+(y2-y1)**2
        for c,(px,py) in P.items():
            if c in (a,b): continue
            t=max(0,min(1,((px-x1)*(x2-x1)+(py-y1)*(y2-y1))/L))
            m=min(m,math.hypot(px-x1-t*(x2-x1),py-y1-t*(y2-y1)))
    return m
# ---- 1. G4 as a 3D lattice
birth=lambda a,b:2+next(i for i,(x,y) in enumerate(zip(a[1:],b[1:])) if x!=y)
SX,SY=3.4,2.6
proj=lambda o: (lambda d2,d3,d4:(SX*d3+o[0]*d2, -SY*d4+o[1]*d2))
best=max(((ox/10,oy/10) for ox in range(8,27) for oy in range(8,23)),
         key=lambda o:(min(clearance({p:proj(o)(*p[1:]) for p in G[4]},arr[4]),0.75), -abs(o[0]-1.7)-abs(o[1]-1.3)))
q=proj(best); pt=lambda *c:"(%.2f,%.2f)"%q(*c)
P={p:q(*p[1:]) for p in G[4]}; print("lattice offset",best,"clearance",round(clearance(P,arr[4]),2))
T=[]
grid=r"\draw[g,opacity=0.13,line width=0.4pt] "
for i in (0,1):
    for d3 in range(3): T.append(grid+pt(i,d3,0)+" -- "+pt(i,d3,3)+";")
    for d4 in range(4): T.append(grid+pt(i,0,d4)+" -- "+pt(i,2,d4)+";")
for d3 in range(3):
    for d4 in range(4): T.append(grid+pt(0,d3,d4)+" -- "+pt(1,d3,d4)+";")
T.append(r"\fill[g,opacity=0.05] "+" -- ".join([pt(1,0,0),pt(1,2,0),pt(1,2,3),pt(1,0,3)])+" -- cycle;")
for p in G[4]: T.append(rf"\node[v] (n{lab(p)}) at {pt(*p[1:])} {{{lab(p)}}};")
for a,b in sorted(arr[4]): T.append(rf"\draw[->,c{birth(a,b)},line width=1.1pt] (n{lab(a)}) -- (n{lab(b)});")
# axes
O=(-1.6,1.3)
for name,(dx,dy) in (("$d_2$",(best[0]*0.8,best[1]*0.8)),("$d_3$",(1.8,0)),("$d_4$",(0,-1.8))):
    T.append(rf"\draw[->] ({O[0]},{O[1]}) -- ++({dx:.2f},{dy:.2f}) node[pos=1.18] {{{name}}};")
for d4 in range(4): T.append(rf"\node[font=\scriptsize] at (-1.1,{-SY*d4}) {{{d4}}};")
for d3 in range(3): T.append(rf"\node[font=\scriptsize] at ({SX*d3},-{SY*3+0.9}) {{{d3}}};")
x,y=q(1,2,0); T.append(rf"\node[font=\scriptsize,anchor=west] at ({x+0.7:.2f},{y:.2f}) {{back sheet: $d_2=1$}};")
x,y=q(0,2,3); T.append(rf"\node[font=\scriptsize,anchor=west] at ({x+0.7:.2f},{y:.2f}) {{front sheet: $d_2=0$}};")
y=-SY*3-1.8
T+=[rf"\node[c2] at (0,{y}) {{born in $G_2$}};",rf"\node[c3] at (3.4,{y}) {{born in $G_3$}};",rf"\node[c4] at (6.8,{y}) {{born in $G_4$}};"]
save('A376148_lattice',T)
# ---- 2. how structure appears: G1..G4, copy of the previous graph, and diamonds
def layout(k):
    pos={(0,):(0,0)}
    for j in range(2,k+1):
        order=sorted(G[j-1],key=lambda p:(pos[p][1],pos[p][0])); col={v:i for i,v in enumerate(order)}
        pos={p:(col[p[:-1]],p[-1]) for p in G[j]}
    return pos
def squares(g):
    out=set()
    for a in g:
        for b,c in itertools.combinations(g[a],2):
            for d in (g[b]&g[c])-{a}:
                out.add(frozenset((a,b,c,d)))
    return out
T=[]; x0=0
for k in range(1,5):
    pos=layout(k); XY={p:(x0+1.5*pos[p][0],-1.9*pos[p][1]) for p in G[k]}
    old={p+(p[-1],) for p in G[k-1]} if k>1 else set()
    for p in G[k]: T.append(rf"\node[v{',draw=c3,text=c3,line width=1pt' if p in old else ''}{',double,double distance=1.3pt' if p==(0,)*k else ''}] (k{k}-{lab(p)}) at ({XY[p][0]:.2f},{XY[p][1]:.2f}) {{{lab(p)}}};")
    for s in squares(G[k]):
        a=min(s,key=lambda p:(p[-1],p)); c=max(s,key=lambda p:(p[-1],p)); b,d=sorted(s-{a,c})
        T.append(r"\begin{scope}[on background layer]\fill[c4,opacity=0.16] "+" -- ".join(f"(k{k}-{lab(p)}.center)" for p in (a,b,c,d))+r" -- cycle;\end{scope}")
    for a,b in sorted(arr[k]):
        st=',c3,line width=1.2pt' if a in old and b in old else ''
        T.append(rf"\draw[->{st}] (k{k}-{lab(a)}) -- (k{k}-{lab(b)});")
    w=1.5*max(c for c,d in pos.values())
    cap={1:"one vertex",2:"an edge",3:"branching",4:"first cycles"}[k]
    T.append(rf"\node[align=center] at ({x0+w/2:.2f},1.4) {{$G_{k}$\\{cap}}};")
    print("G",k,"4-cycles",len(squares(G[k]))); x0+=w+2.6
save('A376148_emergence',T)
# ---- 3. node-level causal order of G1..G4
nodes=[p for k in range(1,5) for p in G[k]]
kids={p:sorted(q for q in nodes if len(q)==len(p)+1 and q[:-1]==p) for p in nodes}
X={};leaf=[0]
def place(p):
    if not kids[p]: X[p]=leaf[0]; leaf[0]+=1
    else:
        for c in kids[p]: place(c)
        X[p]=(X[kids[p][0]]+X[kids[p][-1]])/2
place((0,))
t=lambda p:len(p)+p[-1]
XY={p:(1.55*X[p],-2.1*(t(p)-1)) for p in nodes}
T=[]; right=1.55*(leaf[0]-1)
for tt in range(1,max(map(t,nodes))+1):
    y=-2.1*(tt-1); T.append(rf"\draw[g,opacity=0.13] (-1,{y}) -- ({right+0.7},{y}); \node[font=\scriptsize] at (-1.7,{y}) {{$t={tt}$}};")
for p in nodes: T.append(rf"\node[v] (f{lab(p)}) at ({XY[p][0]:.2f},{XY[p][1]:.2f}) {{{lab(p)}}};")
for k in range(2,5):
    for a in G[k]:
        for b in G[k][a]:
            if b[-1]==a[-1]+1: T.append(rf"\draw[->,dashed,opacity=0.45] (f{lab(a)}) -- (f{lab(b)});")
for p in nodes:
    for c in kids[p]:
        T.append(rf"\draw[->,{'c3' if c[-1]==p[-1] else 'c2'},line width=1.2pt] (f{lab(p)}) -- (f{lab(c)});")
y=-2.1*max(map(t,nodes))+0.9
T+=[rf"\node[c3,anchor=west] at (-1,{y:.2f}) {{shadow, no delay}};",rf"\node[c2,anchor=west] at (3.2,{y:.2f}) {{shadow, delayed}};",rf"\node[anchor=west] at (7.2,{y:.2f}) {{dashed: a walk step within one level}};"]
save('A376148_family',T)
