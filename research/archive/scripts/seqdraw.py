import math, collections
def unfold(adj,root):
    ids={};A=[];P=[]
    def nid(p):
        if p not in ids: ids[p]=len(A);A.append(set());P.append(p)
        return ids[p]
    def go(v,d,seen):
        for w in sorted(adj[v]|{v}):
            a,b=nid((v,d)),nid((w,d+1));A[a].add(b);A[b].add(a)
            if w not in seen: go(w,d+1,seen|{w})
    go(root,0,{root}); return A,P,ids
X,R=13.0,5.5
HEAD=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
 r"\begin{tikzpicture}[draw=neutral,text=neutral,semithick,>={Stealth[length=2mm,width=1.5mm]},x=1mm,y=-1mm,v/.style={draw,circle,minimum size=11mm,inner sep=0pt,font=\ttfamily\tiny,align=center}]"]
TAIL=[r"\end{tikzpicture}",r"\end{document}"]
adj,lab,arr,pos,root=[set()],['0'],set(),[(0,0)],0
for k in range(2,6):
    A,P,ids=unfold(adj,root)
    order=sorted(range(len(adj)),key=lambda i:(pos[i][1],pos[i][0])); col={v:j for j,v in enumerate(order)}
    npos=[(col[v],d) for v,d in P]; nlab=[lab[v]+str(d) for v,d in P]; new=set()
    for a in range(len(A)):
        for b in A[a]:
            (v,d),(w,e)=P[a],P[b]
            if e!=d+1: continue
            if v==w or (v,w) in arr: new.add((a,b))
            else: assert (w,v) in arr; new.add((b,a))
    cols=sorted({p[0] for p in npos}); npos=[(cols.index(c),d) for c,d in npos]
    rk='00' if k==2 else '0'+'1'*(k-2)+'2'; nroot=nlab.index(rk); origin=ids[(root,0)]
    # embedded copy of the previous graph: v -> (v, dist(old root, v)), old root -> new root
    dist={root:0};q=[root]
    for a in q:
        for b in adj[a]:
            if b not in dist: dist[b]=dist[a]+1;q.append(b)
    if k>2:
        psi={v:(nroot if v==root else ids[(v,dist[v])]) for v in range(len(adj))}
        assert len(set(psi.values()))==len(adj) and all(psi[b] in A[psi[a]] for a in range(len(adj)) for b in adj[a])
    else: psi={0:nroot}
    oldN=set(psi.values()); oldE={frozenset((psi[a],psi[b])) for a in range(len(adj)) for b in adj[a]}
    n=len(A); y=[0.0]
    for d in range(max(p[1] for p in npos)):
        dx=max(abs(npos[a][0]-npos[b][0]) for a,b in new if min(npos[a][1],npos[b][1])==d)*X
        r=R+0.4; y.append(y[-1]+max(22.0,r*dx/math.sqrt(X*X-r*r)+1))
    Q=[(c*X,y[d]) for c,d in npos]
    T=list(HEAD)
    for i in range(n):
        ex=('' if i in oldN else ',dashed')+(',very thick' if i==origin else '')+(',double,double distance=0.7mm' if i==nroot else '')
        T.append(rf"  \node[v{ex}] (n{i}) at ({Q[i][0]:.1f},{Q[i][1]:.2f}) {{{nlab[i]}}};")
    for a,b in sorted(new):
        T.append(rf"  \draw[->{',line width=1.2pt' if frozenset((a,b)) in oldE else ',dashed'}] (n{a}) -- (n{b});")
    open(f'A376148_seq_G{k}.tex','w').write('\n'.join(T+TAIL)+'\n')
    print(f"G{k}: nodes {n} edges {len(new)} copied {len(oldN)}/{len(oldE)} root {rk}")
    adj,lab,arr,pos,root=A,nlab,new,npos,nroot
    if k==5:
        hub=lab.index('01111')
        nb=sorted(adj[hub],key=lambda i:(i!=root,len(adj[i]),lab[i]))
        T=list(HEAD)+[r"  \node[v,very thick] (h) at (0,0) {01111\\deg 7};"]
        for j,i in enumerate(nb):
            ex=',double,double distance=0.7mm' if i==root else ''
            T.append(rf"  \node[v{ex}] (m{j}) at ({(j-(len(nb)-1)/2)*18},35) {{{lab[i]}\\deg {len(adj[i])}}};")
            T.append(rf"  \draw[{'->' if (hub,i) in arr else '<-'}] (h) -- (m{j});")
        T.append(rf"  \node[font=\Large] at ({len(nb)/2*18},35) {{$\cdots$}};")
        open('A376148_seq_hub.tex','w').write('\n'.join(T+TAIL)+'\n')
        print("hub neighbours",[(lab[i],len(adj[i])) for i in nb])
