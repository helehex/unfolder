exec(open('multi.py').read().split("states={1")[0])
import math
def layout(H,ppos):
    order=sorted(ppos,key=lambda p:(ppos[p][1],ppos[p][0])); col={v:i for i,v in enumerate(order)}
    return {x:(col[x[0]],x[1]) for x in H}
G1=nx.Graph(); G1.add_node(('x',0)); p1={('x',0):(0,0)}
G2=unfold(G1,('x',0)); states={1:[(G1,p1,None)],2:[(G2,layout(G2,p1),('x',0))]}; trans=[]
for k in (2,3,4):
    states[k+1]=[]
    for i,(H,pos,_) in enumerate(states[k]):
        for r,orb in orbits(H):
            N=unfold(H,r)
            for j,S in enumerate(states[k+1]):
                if iso(N,S[0]): break
            else: j=len(states[k+1]); states[k+1].append((N,layout(N,pos),r))
            trans.append((k,i,r,j))
def delays(N,H,r):
    D=nx.single_source_shortest_path_length(H,r)
    return {x:x[1]-D[x[0]] for x in N}
# proofs check on random trees
for s in range(300):
    n=2+s%9; T=nx.random_labeled_tree(n,seed=s); r=s%n
    U=unfold(T,r); I=sum(1 for v in T if T.degree(v)-(v!=r)>0)
    assert len(U)==2*n+I and U.number_of_edges()==3*n-2 and max(delays(U,T,r).values())<=2
print("tree formulas ok on 300 trees")
for k,i,r,j in trans:
    if k==4:
        N=states[5][j][0]; d=delays(N,states[4][i][0],r); print(i,j,len(N),max(d.values()),end='; ')
print()
# ---------- drawing
HEAD=r"""\documentclass[tikz,border=6pt]{standalone}
\usetikzlibrary{arrows.meta,backgrounds}
\definecolor{g}{HTML}{808080}\definecolor{c2}{HTML}{1F77D0}\definecolor{c3}{HTML}{E8710A}\definecolor{c4}{HTML}{8E44AD}\definecolor{cg}{HTML}{2A9D5C}
\begin{document}
\begin{tikzpicture}[draw=g,text=g,>={Stealth[length=1.6mm,width=1.2mm]}]
"""
T=[]
def save(name): open(name+'.tex','w').write(HEAD+'\n'.join(T)+"\n\\end{tikzpicture}\n\\end{document}\n")
def draw(H,pos,x0,y0,sx,sy,fill,ring=lambda x:False,rad=0.07,width=0.4):
    xy={x:(x0+sx*pos[x][0],y0-sy*pos[x][1]) for x in H}
    for a,b in H.edges():
        if a[1]>b[1]: a,b=b,a
        T.append(r"\draw[line width=%spt] (%.3f,%.3f)--(%.3f,%.3f);"%((width,)+xy[a]+xy[b]))
    for x in H:
        c=fill(x)
        if c: T.append(r"\fill[%s] (%.3f,%.3f) circle(%s);"%((c,)+xy[x]+(rad,)))
        else: T.append(r"\draw (%.3f,%.3f) circle(%s);"%(xy[x]+(rad,)))
        if ring(x): T.append(r"\draw[c4,line width=0.8pt] (%.3f,%.3f) circle(%s);"%(xy[x]+(rad*1.9,)))
    return xy
def parents(H): return lambda x:sum(y[1]==x[1]-1 for y in H[x])
def width(H,pos): return max(pos[x][0] for x in H)
# ---- space of root choices
cols=['c2','c3','cg','c4']
def marked(H,pos,x0,y0,sx,sy,roots,rad):
    xy=draw(H,pos,x0,y0,sx,sy,lambda x:None,rad=rad)
    for r,c in roots:
        T.append(r"\fill[%s] (%.3f,%.3f) circle(%s);"%((c,)+xy[r]+(rad*0.75,)))
        T.append(r"\draw[%s,line width=0.9pt] (%.3f,%.3f) circle(%s);"%((c,)+xy[r]+(rad*1.8,)))
X4=[-8.4,-3.0,2.6,8.0]; 
def arrow(a,b,c='g'): T.append(r"\draw[->,%s,line width=1pt] (%.2f,%.2f)--(%.2f,%.2f);"%((c,)+a+b))
G,P,_=states[1][0]; marked(G,P,0,0,1,1,[(('x',0),'c2')],0.11)
arrow((0,-0.4),(0,-1.1))
G,P,_=states[2][0]; marked(G,P,0,-1.5,0.8,0.8,[(('x',0) and next(x for x in G if x[1]==0),'c2')],0.11)
arrow((0,-2.6),(0,-3.4))
G,P,_=states[3][0]
reps=[(r,j) for k,i,r,j in trans if k==3]
marked(G,P,-0.6,-3.9,1.2,0.9,[(r,cols[n]) for n,(r,j) in enumerate(reps)],0.12)
for n,(r,j) in enumerate(reps):
    H,p,_=states[4][j]; w=width(H,p)*0.55
    arrow((-1.2+0.8*n,-6.1),(X4[n],-7.5),cols[n])
    roots=[(rr,cols[n]) for rr,_ in orbits(H)]
    marked(H,p,X4[n]-w/2,-8.0,0.55,0.75,roots,0.09)
    nk=sum(1 for k,i,_,_ in trans if k==4 and i==j)
    T.append(r"\node[%s,align=center] at (%.2f,-12.0) {%d nodes, cycle rank %d\\%d distinct choices};"%(cols[n],X4[n],len(H),H.number_of_edges()-len(H)+1,nk))
for y,s in ((0,1),(-1.9,2),(-4.8,3),(-9.4,4)): T.append(r"\node at (-12.3,%s) {$G_%d$};"%(y,s))
save('A376148_space')
# ---- gallery of all G5
T=[]; x0=0
for n,(r,j) in enumerate(reps):
    kids=[jj for k,i,_,jj in trans if k==4 and i==j]
    H,p,_=states[4][j]
    draw(H,p,x0+4.1-0.4*width(H,p)/2,0,0.4,0.5,lambda z:None,rad=0.06)
    T.append(r"\draw[->,%s,line width=1pt] (%.2f,-2.3)--(%.2f,-3.4);"%(cols[n],x0+4.1,x0+4.1))
    for m,jj in enumerate(kids):
        N,q,_=states[5][jj]; par=parents(N)
        draw(N,q,x0+2.9*(m%3),-4.2-5.6*(m//3),2.3/max(width(N,q),1),0.5,lambda z:'c4' if par(z)>1 else 'g',rad=0.05,width=0.25)
    x0+=10.2
save('A376148_gallery')
# ---- diamonds taking effect: causal views coloured by delay
T=[]
pal={0:'c3',1:'g',2:'c2'}
def view(H,pos,prev,r,x0,y0,title,sx):
    d=delays(H,prev,r); par=parents(H); w=width(H,pos)*sx
    draw(H,pos,x0,y0,sx,1.0,lambda z:pal.get(d[z],'cg'),ring=lambda z:par(z)>1,rad=0.11)
    s=stats(H); T.append(r"\node[align=center] at (%.2f,%.2f) {%s\\%d nodes, merge points: %d, longest delay: %d};"%(x0+w/2,y0+1.0,title,s['n'],s['orn'],max(d.values())))
    return w
path=[0]
y0=0
for row,(choice,name) in enumerate(((0,'root $000$, then the stationary root'),(2,'root $011$ (the fork), then its top root'))):
    r3,j=reps[choice]; H4,p4,_=states[4][j]
    x=0
    w=view(H4,p4,states[3][0][0],r3,x,y0,'$G_4$: '+['root $000$','root $011$'][row],0.75); x+=max(w,5)+2.5
    r4=next(z for z in H4 if z[1]==0); N=unfold(H4,r4); q=layout(N,p4)
    view(N,q,H4,r4,x,y0,'$G_5$: then its stationary root',0.75)
    y0-=12
for n,(c,s) in enumerate((('c3','delay 0 (copy)'),('g','delay 1'),('c2','delay 2'),('cg','delay 3+ (needs a cycle)'))):
    T.append(r"\fill[%s] (%.1f,%.1f) circle(0.11); \node[anchor=west] at (%.1f,%.1f) {%s};"%(c,n*3.6,y0+2.3,n*3.6+0.2,y0+2.3,s))
T.append(r"\draw[c4,line width=0.8pt] (15.8,%.1f) circle(0.2); \node[anchor=west] at (16.1,%.1f) {merge (2+ possible causes)};"%(y0+2.3,y0+2.3))
save('A376148_causal5')
