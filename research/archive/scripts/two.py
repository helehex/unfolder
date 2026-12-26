import math
src=open('seqdraw.py').read()
exec(src[:src.index("adj,lab,arr,pos,root=[set()]")])
def dists(adj,r):
    d={r:0};q=[r]
    for a in q:
        for b in adj[a]:
            if b not in d: d[b]=d[a]+1;q.append(b)
    return d
E=lambda adj:{frozenset((a,b)) for a in range(len(adj)) for b in adj[a]}
adj,lab,arr,pos,root=[set()],['0'],set(),[(0,0)],0
prevA=None                     # flat copy  G_{k-2} -> G_{k-1}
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
    nroot=nlab.index('00' if k==2 else '0'+'1'*(k-2)+'2'); origin=ids[(root,0)]
    dist=dists(adj,root)
    flat={v:(nroot if v==root else ids[(v,dist[v])]) for v in range(len(adj))}
    if k>=4:
        # replay: redo the previous unfolding inside the copy of G_{k-2} that sits in G_{k-1}
        replay={v:ids[(prevA[pv],m)] for v,(pv,m) in enumerate(prevP)}
        assert len(set(replay.values()))==len(adj)
        assert all(frozenset((replay[a],replay[b])) in E(A) for a in range(len(adj)) for b in adj[a])
        assert all(npos[replay[v]][1]==pos[v][1] for v in replay)     # same rows as previous diagram
        assert replay[root]==nroot                                   # root goes to root
        fN,rN=set(flat.values()),set(replay.values())
        fE={frozenset((flat[a],flat[b])) for a,b in map(tuple,E(adj))}
        rE={frozenset((replay[a],replay[b])) for a,b in map(tuple,E(adj))}
        print(f"G{k}: flat {len(fN)} nodes/{len(fE)} edges, replay {len(rN)}/{len(rE)}, shared {len(fN&rN)}/{len(fE&rE)}, neither {len(A)-len(fN|rN)}")
        n=len(A); y=[0.0]
        for d in range(max(p[1] for p in npos)):
            dx=max(abs(npos[a][0]-npos[b][0]) for a,b in new if min(npos[a][1],npos[b][1])==d)*X
            r=R+0.4; y.append(y[-1]+max(22.0,r*dx/math.sqrt(X*X-r*r)+1))
        Q=[(c*X,y[d]) for c,d in npos]
        style=lambda f,r: 'both' if f and r else 'flat' if f else 'replay' if r else 'fresh'
        T=HEAD[:3]+[r"\definecolor{flatc}{HTML}{1F77D0}",r"\definecolor{repc}{HTML}{E8710A}",r"\definecolor{bothc}{HTML}{8E44AD}"]+HEAD[3:]
        T+=[r"\tikzset{flat/.style={draw=flatc,text=flatc,line width=1.2pt},replay/.style={draw=repc,text=repc,line width=1.2pt},both/.style={draw=bothc,text=bothc,line width=1.6pt},fresh/.style={dashed}}"]
        for i in range(n):
            ex=(',very thick' if i==origin else '')+(',double,double distance=0.7mm' if i==nroot else '')
            T.append(rf"  \node[v,{style(i in fN,i in rN)}{ex}] (n{i}) at ({Q[i][0]:.1f},{Q[i][1]:.2f}) {{{nlab[i]}}};")
        for a,b in sorted(new):
            e=frozenset((a,b)); T.append(rf"  \draw[->,{style(e in fE,e in rE)}] (n{a}) -- (n{b});")
        open(f'A376148_copies_G{k}.tex','w').write('\n'.join(T+TAIL)+'\n')
    prevA,prevP=flat,P
    adj,lab,arr,pos,root=A,nlab,new,npos,nroot
