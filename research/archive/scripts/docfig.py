H=open('space.py').read().split('HEAD=r"""')[1].split('"""')[0]
def save(n,T): open(n+'.tex','w').write(H+'\n'.join(T)+"\n\\end{tikzpicture}\n\\end{document}\n")
# lassos
T=[]
P={'r':(0,0),'a':(1.6,0),'b':(1.6,-1.6),'c':(0,-1.6)}
def lasso(x0,title,walk,kind,col):
    for u,v in ('ra','ab','bc','cr'): T.append(r"\draw[opacity=0.5] (%.2f,%.2f)--(%.2f,%.2f);"%(x0+P[u][0],P[u][1],x0+P[v][0],P[v][1]))
    for i,(u,v) in enumerate(zip(walk,walk[1:])):
        a=(x0+P[u][0],P[u][1]); b=(x0+P[v][0],P[v][1])
        if u==v: T.append(r"\draw[->,%s,line width=1.3pt] (%.2f,%.2f) .. controls (%.2f,%.2f) and (%.2f,%.2f) .. (%.2f,%.2f);"%((col,)+(a[0]+0.05,a[1]+0.05,a[0]+1.1,a[1]+0.6,a[0]+1.1,a[1]-0.6,a[0]+0.08,a[1]-0.08)))
        elif len(walk)==3 and walk[0]==walk[2]: T.append(r"\draw[->,%s,line width=1.3pt] (%.2f,%.2f) to[bend left=28] (%.2f,%.2f);"%((col,)+a+b))
        else: T.append(r"\draw[->,%s,line width=1.3pt,shorten >=4pt,shorten <=4pt] (%.2f,%.2f)--(%.2f,%.2f);"%((col,)+a+b))
    for v,(x,y) in P.items():
        T.append(r"\fill[g] (%.2f,%.2f) circle(0.09); \node[font=\small,%s=2pt] at (%.2f,%.2f) {$%s$};"%(x0+x,y,{'r':'above left','a':'above right','b':'below right','c':'below left'}[v],x0+x,y,v))
    T.append(r"\draw[line width=1.6pt] (%.2f,0) circle(0.2);"%x0)
    T.append(r"\node at (%.2f,1.3) {%s};"%(x0+0.8,title))
    for d,v in enumerate(walk):
        y=-3.2-1.0*d; last=d==len(walk)-1
        if d: T.append(r"\draw (%.2f,%.2f)--(%.2f,%.2f);"%(x0+0.3,y+1.0,x0+0.3,y))
    for d,v in enumerate(walk):
        y=-3.2-1.0*d; last=d==len(walk)-1
        T.append(r"\fill[%s] (%.2f,%.2f) circle(0.13); \node[anchor=west,%s] at (%.2f,%.2f) {$(%s,%d)$%s};"%(col if last else 'g',x0+0.3,y,col if last else 'g',x0+0.55,y,v,d,' '+kind if last else ''))
lasso(0,'loop of 1','raa','stay','g')
lasso(5,'loop of 2','rar','echo','c2')
lasso(10,'loop of 4','rabcr','echo','c2')
T.append(r"\node[anchor=east,font=\small] at (-1,-0.8) {walk on $G$}; \node[anchor=east,font=\small] at (-1,-4.2) {becomes};")
save('A376148_lasso',T)
# signatures on G4 (history 0^omega)
exec(open('base.py').read())
pos={(0,):(0,0)}
for j in range(2,5):
    order=sorted(G[j-1],key=lambda p:(pos[p][1],pos[p][0])); col={v:i for i,v in enumerate(order)}
    pos={p:(col[p[:-1]],p[-1]) for p in G[j]}
XY={p:(3.1*pos[p][0],-2.8*pos[p][1]) for p in G[4]}
T=[]
for p in G[4]: T.append(r"\node[draw=g,circle,minimum size=11mm,inner sep=0pt,font=\ttfamily\small] (n%s) at (%.2f,%.2f) {%s};"%((lab(p),)+XY[p]+(lab(p),)))
for a,b in sorted((a,b) for a in G[4] for b in G[4][a] if b[-1]==a[-1]+1):
    d=[y-x for x,y in zip(a,b)]; j=next(i for i,v in enumerate(d) if v); assert d[-1]==1
    sig=''.join({0:'0',1:'$+$',-1:'$-$'}[v] for v in d[1:])
    c={1:'c2',2:'c3',3:'c4'}[j]
    dx=pos[b][0]-pos[a][0]; dy=pos[b][1]-pos[a][1]
    pp={('0111','0002'):0.28,('0000','0111'):0.55}.get((lab(a),lab(b)),0.5)
    side='right' if dx==0 else ('above right' if dx*dy>0 else 'above left')
    T.append(r"\draw[->,%s,line width=1.1pt] (n%s)--(n%s) node[pos=%s,%s,inner sep=1.5pt,font=\ttfamily\small,text=%s] {%s};"%(c,lab(a),lab(b),pp,side,c,sig))
y=-2.8*3-1.4
T.append(r"\node[c2] at (1,%.1f) {born at level 2}; \node[c3] at (5.5,%.1f) {born at level 3}; \node[c4] at (10,%.1f) {born at level 4};"%(y,y,y))
save('A376148_signature',T)
