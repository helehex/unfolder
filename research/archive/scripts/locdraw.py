import math
exec(open('loc.py').read().split('for R in range(1,8)')[0])
X,R=13.0,5.5; D=4
for k,(adj,lab,arr,pos,origin,nxt) in enumerate(run(9,D),1):
    n=len(adj); depth=max(p[1] for p in pos); y=[0.0]
    for d in range(depth):
        dx=max(abs(pos[a][0]-pos[b][0]) for a,b in arr if min(pos[a][1],pos[b][1])==d)*X
        r=R+0.4; y.append(y[-1]+max(22.0,r*dx/math.sqrt(X*X-r*r)+1))
    P=[(c*X,y[d]) for c,d in pos]; assert len(set(P))==len(set(lab))==n
    for a,b in arr:
        (x1,y1),(x2,y2)=P[a],P[b]
        for j,(px,py) in enumerate(P):
            if j in (a,b): continue
            t=max(0,min(1,((px-x1)*(x2-x1)+(py-y1)*(y2-y1))/((x2-x1)**2+(y2-y1)**2)))
            assert math.hypot(px-x1-t*(x2-x1),py-y1-t*(y2-y1))>R
    T=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
       r"\begin{tikzpicture}[draw=neutral,text=neutral,semithick,>={Stealth[length=2mm,width=1.5mm]},x=1mm,y=-1mm,v/.style={draw,circle,minimum size=11mm,inner sep=0pt,font=\ttfamily\tiny}]"]
    for i in range(n):
        ex=(',very thick' if i==origin else '')+(',double,double distance=0.7mm' if i==nxt else '')
        T.append(rf"  \node[v{ex}] (n{i}) at ({P[i][0]:.1f},{P[i][1]:.2f}) {{{lab[i]}}};")
    T+=[rf"  \draw[->] (n{a}) -- (n{b});" for a,b in sorted(arr)]
    T+=[r"\end{tikzpicture}",r"\end{document}"]
    open(f'A376148_0101_G{k}.tex','w').write('\n'.join(T)+'\n')
    print(k,n,len(arr),"origin",lab[origin],"next",lab[nxt])
