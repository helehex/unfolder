exec(open('space.py').read().split("# proofs check")[0])
exec("def parents(H): return lambda x:sum(y[1]==x[1]-1 for y in H[x])")
HEAD=open('space.py').read().split('HEAD=r"""')[1].split('"""')[0]
def save(name,T): open(name+'.tex','w').write(HEAD+'\n'.join(T)+"\n\\end{tikzpicture}\n\\end{document}\n")
# copy theorem check: every small connected bipartite graph, every root
from networkx.generators.atlas import graph_atlas_g
for G in graph_atlas_g()[1:]:
    if nx.is_connected(G) and nx.is_bipartite(G):
        for r in G:
            U=unfold(G,r); D=nx.single_source_shortest_path_length(G,r)
            S=U.subgraph([(v,D[v]) for v in G])
            assert len(S)==len(G) and nx.is_isomorphic(S,G)
print("copy theorem ok")
# ---- fine causal structure G1..G5, stationary history
G1=nx.Graph(); G1.add_node(('x',0)); Gs=[G1]; R=[('x',0)]
for k in range(2,6):
    Gs.append(unfold(Gs[-1],R[-1])); R.append((R[-1],0))
nodes=[x for H in Gs for x in H]
kids={x:[] for x in nodes}
for H in Gs[1:]:
    for x in H: kids[x[0]].append(x)
for x in kids: kids[x].sort(key=lambda z:z[1])
X={}; t={R[0]:1}; leaf=[0]
def place(x,k):
    t[x]=k+x[1]
    for c in kids[x]: place(c,k+1)
    if kids[x]: X[x]=(X[kids[x][0]]+X[kids[x][-1]])/2
    else: X[x]=leaf[0]; leaf[0]+=1
place(R[0],1)
XY={x:(0.34*X[x],-1.5*(t[x]-1)) for x in nodes}
pal={0:'c3',1:'g',2:'c2'}; col=lambda d:pal.get(d,'cg')
T=[]; right=0.34*(leaf[0]-1)
for s in range(1,max(t.values())+1):
    y=-1.5*(s-1); T.append(r"\draw[g,opacity=0.12] (-0.5,%.2f)--(%.2f,%.2f); \node[font=\small] at (-1.3,%.2f) {$t=%d$};"%(y,right+0.4,y,y,s))
for H in Gs[1:]:
    for a,b in H.edges():
        if a[1]>b[1]: a,b=b,a
        T.append(r"\draw[dashed,opacity=0.22,line width=0.3pt] (%.3f,%.3f)--(%.3f,%.3f);"%(XY[a]+XY[b]))
for x in nodes:
    for c in kids[x]:
        T.append(r"\draw[%s,line width=0.9pt] (%.3f,%.3f)--(%.3f,%.3f);"%((col(c[1]-x[1]),)+XY[x]+XY[c]))
for k,H in enumerate(Gs):
    par=parents(H)
    for x in H:
        d=0 if k==0 else x[1]-x[0][1]
        T.append(r"\fill[%s] (%.3f,%.3f) circle(0.1);"%((col(d),)+XY[x]))
        if par(x)>1: T.append(r"\draw[c4,line width=0.8pt] (%.3f,%.3f) circle(0.17);"%XY[x])
y=-1.5*max(t.values())+0.3
for i,(c,s) in enumerate((('c3','delay 0 (copy)'),('g','delay 1'),('c2','delay 2'),('cg','delay 3+'))):
    T.append(r"\fill[%s] (%.1f,%.2f) circle(0.11); \node[anchor=west] at (%.1f,%.2f) {%s};"%(c,i*3.8,y,i*3.8+0.2,y,s))
T.append(r"\draw[c4,line width=0.8pt] (15.4,%.2f) circle(0.2); \node[anchor=west] at (15.7,%.2f) {merge (2+ possible causes)};"%(y,y))
save('A376148_fine5',T)
merges=[sum(parents(H)(x)>1 for x in H) for H in Gs]
print("sizes",[len(H) for H in Gs],"merges",merges,"tmax",max(t.values()))
# ---- the stay-root history settles
H=G1; pos={('x',0):(0,0)}; r=('x',0); seq=[(H,pos)]; roots_=[r]
for k in range(2,7):
    N=unfold(H,r); pos=layout(N,pos); H=N
    o=(r,0); r=(r,1); seq.append((H,pos)); roots_.append(r)
def ball(H,R):
    o=next(x for x in H if x[1]==0 and not (False)); S=H.subgraph([x for x in H if x[1]<=R]).copy()
    for x in S: S.nodes[x]['m']=str(x[1])
    return S
for k in range(2,6):
    assert nx.is_isomorphic(ball(seq[k-1][0],k-2),ball(seq[k][0],k-2),node_match=lambda p,q:p['m']==q['m'])
print("settling ok; sizes",[len(s[0]) for s in seq])
T=[]; y0=0
for k in range(2,7):
    H,pos=seq[k-1]; B=H.subgraph([x for x in H if x[1]<=5]); sx=0.6; x0=0
    xs={v:i for i,v in enumerate(sorted({pos[x][0] for x in B}))}
    p={x:(pos[x][0],x[1]) for x in B}
    w=max(pos[x][0] for x in B)*sx
    xy={x:(x0+sx*p[x][0],y0-0.8*p[x][1]) for x in B}
    for a,b in B.edges():
        c='c3' if max(a[1],b[1])<=k-2 else 'g'
        T.append(r"\draw[%s] (%.3f,%.3f)--(%.3f,%.3f);"%((c,)+xy[a]+xy[b]))
    nxt=None
    for x in B:
        T.append(r"\fill[%s] (%.3f,%.3f) circle(0.09);"%(('c3' if x[1]<=k-2 else 'g',)+xy[x]))
    T.append(r"\draw[line width=1.8pt] (%.3f,%.3f) circle(0.2);"%xy[roots_[k-1]])
    T.append(r"\node[font=\large] at (-1.2,%.2f) {$G_%d$};"%(y0,k))
    y0-=0.8*max(x[1] for x in B)+1.3
save('A376148_settle',T)
