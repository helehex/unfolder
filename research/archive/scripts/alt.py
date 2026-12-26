import math, sys, time, collections
sys.setrecursionlimit(20000)
CAP=3_000_000                                   # hard cap on walk-search steps per unfolding
def unfold(adj,root):
    ids={};A=[];P=[];cnt=[0]
    def nid(p):
        if p not in ids: ids[p]=len(A);A.append(set());P.append(p)
        return ids[p]
    seen={root}
    def go(v,d,me):
        cnt[0]+=1
        if cnt[0]>CAP: raise OverflowError
        for w in sorted(adj[v]|{v}):
            c=nid((w,d+1));A[me].add(c);A[c].add(me)
            if w not in seen: seen.add(w);go(w,d+1,c);seen.discard(w)
    go(root,0,nid((root,0)))
    return A,P,ids
X,R=13.0,5.5
adj,lab,arr,pos,root=[set()],['dot'],set(),[(0,0)],0
graphs=[(adj,lab,arr,pos,0,0)]
for k in range(1,12):
    c=(k-1)%2                                    # choices 0,1,0,1,...
    t=time.time()
    try: A,P,ids=unfold(adj,root)
    except OverflowError: print(f"G{k+1}: stopped at the search cap");break
    order=sorted(range(len(adj)),key=lambda i:(pos[i][1],pos[i][0])); col={v:j for j,v in enumerate(order)}
    npos=[(col[v],d) for v,d in P]; nlab=[lab[v]+str(d) for v,d in P]; new=set()
    for a in range(len(A)):
        for b in A[a]:
            (v,d),(w,e)=P[a],P[b]
            if e!=d+1: continue
            if v==w or (v,w) in arr: new.add((a,b))
            else: assert (w,v) in arr; new.add((b,a))
    assert len(set(npos))==len(A)==len(set(nlab))
    origin=ids[(root,0)]; nxt=ids[(root,c)]
    adj,lab,arr,pos,root=A,nlab,new,npos,nxt
    print(f"G{k+1}: nodes {len(A)} edges {len(new)} depth {max(p[1] for p in npos)} next root {nlab[nxt]} degree {len(A[nxt])} origin degree {len(A[origin])} {time.time()-t:.1f}s",flush=True)
    graphs.append((adj,lab,arr,pos,origin,nxt))
    if len(A)>2000: break

for k,(adj,lab,arr,pos,origin,nxt) in enumerate(graphs,1):
    n=len(adj); depth=max(p[1] for p in pos); dots=depth>7
    y=[0.0]
    for d in range(depth):
        dx=max(abs(pos[a][0]-pos[b][0]) for a,b in arr if min(pos[a][1],pos[b][1])==d)*X
        r=R+0.4; y.append(y[-1]+max(22.0,r*dx/math.sqrt(X*X-r*r)+1))
    P=[(c*X,y[d]) for c,d in pos]
    for a,b in arr:                           # no straight edge may touch a third node
        (x1,y1),(x2,y2)=P[a],P[b]
        for j,(px,py) in enumerate(P):
            if j in (a,b) or pos[j][1] not in (pos[a][1],pos[b][1]): continue
            t=max(0,min(1,((px-x1)*(x2-x1)+(py-y1)*(y2-y1))/((x2-x1)**2+(y2-y1)**2)))
            assert math.hypot(px-x1-t*(x2-x1),py-y1-t*(y2-y1))>R
    style="circle,fill=neutral,draw=none,minimum size=3mm,inner sep=0pt" if dots else r"draw,circle,minimum size=11mm,inner sep=0pt,font=\ttfamily\tiny"
    T=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
       rf"\begin{{tikzpicture}}[draw=neutral,text=neutral,semithick,>={{Stealth[length=2mm,width=1.5mm]}},x=1mm,y=-1mm,v/.style={{{style}}}]"]
    for i in range(n):
        extra=''
        if i==origin: extra+=',minimum size=5mm' if dots else ',very thick'
        if i==nxt: extra+=',draw=neutral,double,double distance=1mm' if dots else ',double,double distance=0.7mm'
        T.append(rf"  \node[v{extra}] (n{i}) at ({P[i][0]:.1f},{P[i][1]:.2f}) {{{'' if dots else lab[i]}}};")
    T+=[rf"  \draw[->] (n{a}) -- (n{b});" for a,b in sorted(arr)]
    T+=[r"\end{tikzpicture}",r"\end{document}"]
    open(f'A376148_alt_G{k}.tex','w').write('\n'.join(T)+'\n')
    print("wrote",k,n,depth,"columns",1+max(p[0] for p in pos),"m",round(max(p[0] for p in P)/1000,2),round(y[-1]/1000,2))
