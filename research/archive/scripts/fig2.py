exec(open('base.py').read()); exec(open('fig.py').read().split('# ---- 1.')[0].replace("exec(open('base.py').read())",""))
def layout(H,k):
    pos={(0,):(0,0)}
    for j in range(2,k+1):
        order=sorted(H[j-1],key=lambda p:(pos[p][1],pos[p][0])); col={v:i for i,v in enumerate(order)}
        pos={p:(col[p[:-1]],p[-1]) for p in H[j]}
    return pos
# ---- panels: two histories and the chain neither one took
P=lambda s:tuple(map(int,s))
pos=layout(G,5)
keep=['00000','00111','01111','00022','01113','01124']
cols=sorted({pos[P(s)][0] for s in keep}); cx={c:i for i,c in enumerate(cols)}
union=[('00000','00111'),('00000','01111'),('00111','00022'),('01111','00022'),('00022','01113'),('01113','01124')]
for a,b in union: assert P(b) in G[5][P(a)]
T=[]
panels=[("history A",'c2',['00000','01111','00022','01113'],"0000, 0111, 0002, 0111\\\\stops: 0111 again"),
        ("history B",'c3',['00000','00111','00022','01113','01124'],"0000, 0011, 0002, 0111, 0112\\\\never repeats"),
        ("phantom path",'c4',['00000','01111','00022','01113','01124'],"in the union graph only:\\\\no walk took it")]
for i,(title,c,path,cap) in enumerate(panels):
    x0=i*6.4; on=set(zip(path,path[1:]))
    for s in keep:
        x,y=cx[pos[P(s)][0]]*1.5+x0,-1.9*pos[P(s)][1]
        T.append(rf"\node[v{f',draw={c},text={c},line width=1pt' if s in path else ',opacity=0.35'}] (p{i}-{s}) at ({x:.2f},{y:.2f}) {{{s}}};")
    for a,b in union:
        st=f"{c},line width=1.4pt" if (a,b) in on else "opacity=0.35"
        T.append(rf"\draw[->,{st}] (p{i}-{a}) -- (p{i}-{b});")
    mid=x0+1.5*(len(cols)-1)/2
    T.append(rf"\node[{c}] at ({mid},1.4) {{{title}}};")
    T.append(rf"\node[align=center,font=\footnotesize] at ({mid},-9) {{{cap}}};")
save('A376148_phantom',T)
# ---- fine causal graph of G5 for two root choices
for name,pick,nxt in (("r0",lambda r:r+(0,),0),("r1",lambda r:r+(1,),1)):
    H={1:{(0,):set()}}; A={}; r=(0,)
    for k in range(2,6):
        H[k]=unfold(H[k-1],r); used=r; r=pick(r)
    g=H[5]; pos=layout(H,5); E=[(a,b) for a in g for b in g[a] if b[-1]==a[-1]+1]
    par={b:sum(1 for x,y in E if y==b) for b in g}; live={a for a,b in E}
    X=1.45; Y=2.0
    while True:
        xy={p:(X*pos[p][0],-Y*pos[p][1]) for p in g}
        c=clearance({p:(x/1.1,y/1.1) for p,(x,y) in xy.items()},E)  # units of node diameter
        if c>=0.5 or Y>=7: break
        Y+=0.25
    print(name,"nodes",len(g),"edges",len(E),"row gap",Y,"clear",round(c,2),"width",max(v[0] for v in pos.values()))
    T=[r"\tikzset{v/.append style={minimum size=11mm}}"]
    for p in g:
        st=''
        if par[p]>1: st+=',draw=c4,text=c4,line width=1.1pt'
        if p not in live: st+=',dashed'
        if p==r: st+=',double,double distance=1.2pt'
        T.append(rf"\node[v{st}] (n{lab(p)}) at ({xy[p][0]:.2f},{xy[p][1]:.2f}) {{{lab(p)}}};")
    for a,b in E: T.append(rf"\draw[->,{'c4,opacity=0.75' if par[b]>1 else 'opacity=0.7'}] (n{lab(a)}) -- (n{lab(b)});")
    for d in range(max(p[-1] for p in g)+1): T.append(rf"\node[font=\scriptsize] at (-1.4,{-Y*d}) {{depth {d}}};")
    w=X*max(v[0] for v in pos.values())
    root="stationary choice (r,0)" if nxt==0 else "choice (r,1)"
    T.append(rf"\node at ({w/2},1.5) {{$G_5$, {root}. Column = shadow in $G_4$.}};")
    y=-Y*max(p[-1] for p in g)-1.4
    T.append(rf"\node[font=\footnotesize] at ({w/2},{y:.2f}) {{\textcolor{{c4}}{{purple}}: two or more possible causes \quad dashed: causes nothing \quad double circle: next root}};")
    save('A376148_causal_G5_'+name,T)
