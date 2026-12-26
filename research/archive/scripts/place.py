import math, re
src=open('grid.py').read(); exec(src[:src.index('HEAD=')])
X,R=13.0,5.5
def strict(W):
    """column of node = rank of its id in the reading order (depth, then column) of this same grid"""
    n=len(W); ids={w for w,d in W.values()}
    col={w:k for k,w in enumerate(sorted(ids))}
    for it in range(100):
        order=sorted(ids,key=lambda i:(W[i][1],col[W[i][0]]))
        new={w:k for k,w in enumerate(order)}
        if new==col: break
        col=new
    else: raise SystemExit("no fixed point")
    pos=[(col[W[i][0]],W[i][1]) for i in range(n)]
    # check: unique cells, and column order == reading order of the ids as drawn
    assert len(set(pos))==n
    assert sorted(ids,key=lambda i:(pos[i][1],pos[i][0]))==sorted(ids,key=col.get)
    return pos,len(ids)
for depth in (8,9,10):
    adj,W,_,arr,_=build(depth+1); n=len(adj); pos,nc=strict(W)
    y=[0.0]
    for d in range(depth):
        dx=max(abs(pos[a][0]-pos[b][0]) for a,b in arr if min(pos[a][1],pos[b][1])==d)*X
        r=R+0.4; y.append(y[-1]+max(30.0,r*dx/math.sqrt(X*X-r*r)+1))
    P=[(c*X,y[d]) for c,d in pos]
    s=1 if depth<10 else 0.85
    T=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
       rf"\begin{{tikzpicture}}[draw=neutral,line width=0.6pt,>={{Stealth[length={2*s}mm,width={1.5*s}mm]}},x={s}mm,y=-{s}mm,v/.style={{circle,fill=neutral,draw=none,minimum size=3mm,inner sep=0pt,outer sep=0pt}}]"]
    T+=[rf"  \node[v{',minimum size=5mm' if i==1 else ''}] (n{i}) at ({P[i][0]:.1f},{P[i][1]:.2f}) {{}};" for i in range(n)]
    T+=[rf"  \draw[->] (n{a}) -- (n{b});" for a,b in sorted(arr)]
    T+=[r"\end{tikzpicture}",r"\end{document}"]
    open(f'A376148_limit_depth{depth}.tex','w').write('\n'.join(T)+'\n')
    print(depth,n,len(arr),nc,"root",pos[1],"true root",pos[0],"row1",sorted(pos[i][0] for i in range(n) if pos[i][1]==1),
          "size m",round(max(p[0] for p in P)*s/1000,2),round(y[-1]*s/1000,2),flush=True)
