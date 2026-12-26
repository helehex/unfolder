import math, sys
sys.path.insert(0,'v'); import verify as V
src=open('place.py').read(); exec(src[:src.index('for depth in (8,9,10)')])
X,R=13.0,5.5
for depth in (3,5):
    adj,W,_,arr,_=build(depth+1); n=len(adj); pos,nc=strict(W)
    nodes,edges=V.unfold({i:set(adj[i]) for i in range(n)},0,depth)   # literal check
    assert nodes==set(W.values()) and {frozenset(e) for e in edges}=={frozenset((W[a],W[b])) for a in range(n) for b in adj[a]}
    K=depth+1; lab=[(1,)*K,(1,)*(K-1)+(0,)]
    for i in range(2,n): w,d=W[i]; lab.append(lab[w][1:]+(d,))
    text=['..'+''.join(map(str,l)) for l in lab]; assert len(set(text))==n
    y=[0.0]
    for d in range(depth):
        dx=max(abs(pos[a][0]-pos[b][0]) for a,b in arr if min(pos[a][1],pos[b][1])==d)*X
        r=R+0.4; y.append(y[-1]+max(22.0,r*dx/math.sqrt(X*X-r*r)+1))
    P=[(c*X,y[d]) for c,d in pos]
    for a,b in arr:                       # no straight edge may touch a third node
        (x1,y1),(x2,y2)=P[a],P[b]
        for j,(px,py) in enumerate(P):
            if j in (a,b): continue
            t=max(0,min(1,((px-x1)*(x2-x1)+(py-y1)*(y2-y1))/((x2-x1)**2+(y2-y1)**2)))
            assert math.hypot(px-x1-t*(x2-x1),py-y1-t*(y2-y1))>R
    T=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
       r"\begin{tikzpicture}[draw=neutral,text=neutral,semithick,>={Stealth[length=2mm,width=1.5mm]},x=1mm,y=-1mm,v/.style={draw,circle,minimum size=11mm,inner sep=0pt,font=\ttfamily\tiny}]"]
    T+=[rf"  \node[v{',very thick' if i==1 else ''}] (n{i}) at ({P[i][0]:.1f},{P[i][1]:.2f}) {{{text[i]}}};" for i in range(n)]
    T+=[rf"  \draw[->] (n{a}) -- (n{b});" for a,b in sorted(arr)]
    T+=[r"\end{tikzpicture}",r"\end{document}"]
    open(f'A376148_limit_depth{depth}.tex','w').write('\n'.join(T)+'\n')
    print(depth,n,len(arr),nc,"root",pos[1],"true root",pos[0])
