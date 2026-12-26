import math
src=open('grid.py').read(); exec(src[:src.index('HEAD=')])
X,R=13.0,5.5            # column spacing, node radius (mm)
for depth in (8,9,10):
    adj,W,pos,arr,nc=build(depth+1); n=len(adj); K=depth+1
    lab=[(1,)*K,(1,)*(K-1)+(0,)]
    for i in range(2,n): w,d=W[i]; lab.append(lab[w][1:]+(d,))
    text=['..'+''.join('A' if x==10 else str(x) for x in l) for l in lab]
    assert len(set(text))==n
    # row gaps: tall enough that a straight edge cannot touch a neighbouring node
    y=[0.0]
    for d in range(depth):
        dx=max(abs(pos[a][0]-pos[b][0]) for a,b in arr if min(pos[a][1],pos[b][1])==d)*X
        r=R+0.4
        y.append(y[-1]+max(30.0, r*dx/math.sqrt(X*X-r*r)+1))
    P=[(c*X,y[d]) for c,d in pos]
    # check every edge against every node in its two rows
    byrow={}
    for i in range(n): byrow.setdefault(pos[i][1],[]).append(i)
    worst=1e9
    for a,b in arr:
        (x1,y1),(x2,y2)=P[a],P[b]; L2=(x2-x1)**2+(y2-y1)**2
        for d in (pos[a][1],pos[b][1]):
            for j in byrow[d]:
                if j in (a,b): continue
                px,py=P[j]; t=max(0,min(1,((px-x1)*(x2-x1)+(py-y1)*(y2-y1))/L2))
                worst=min(worst,math.hypot(px-x1-t*(x2-x1),py-y1-t*(y2-y1)))
    assert worst>R
    T=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
       r"\begin{tikzpicture}[draw=neutral,text=neutral,line width=0.6pt,>={Stealth[length=2mm,width=1.5mm]},x=1mm,y=-1mm,v/.style={draw,circle,minimum size=11mm,inner sep=0pt,font=\ttfamily\fontsize{3.6}{4}\selectfont}]"]
    T+=[rf"  \node[v{',very thick' if i==1 else ''}] (n{i}) at ({P[i][0]:.1f},{P[i][1]:.2f}) {{{text[i]}}};" for i in range(n)]
    T+=[rf"  \draw[->] (n{a}) -- (n{b});" for a,b in sorted(arr)]
    T+=[r"\end{tikzpicture}",r"\end{document}"]
    open(f'A376148_limit_depth{depth}.tex','w').write('\n'.join(T)+'\n')
    print(depth,n,len(arr),"size m",round((nc-1)*X/1000,2),round(y[-1]/1000,2),"clearance",round(worst,2),flush=True)
