import sys, math, cmath, subprocess
def build(D):
    src=open('boot.py').read().replace('range(1,15)',f'range(1,{D})').replace('print(f"distance','0 and print(f"distance')
    g={'__name__':'b'}; exec(src,g)
    adj,W=g['adj'],g['W']; n=len(adj)
    key={0:(-1,()),1:(0,(-1,()))}
    for i in range(2,n): key[i]=(W[i][1],key[W[i][0]])
    ids=sorted({W[i][0] for i in range(n)},key=key.get); col={w:c for c,w in enumerate(ids)}
    pos=[(col[W[i][0]],W[i][1]) for i in range(n)]
    assert len(set(pos))==n and pos[1]==(0,0) and pos[0]==(0,1)
    arr=set()
    for a,b in sorted(((a,b) for a in range(n) for b in adj[a] if a<b),key=lambda e:(max(e),min(e))):
        (v,d),(w,e)=W[a],W[b]; assert abs(d-e)==1
        if v==w: arr.add((a,b) if d<e else (b,a))
        else: arr.add((a,b) if (v,w) in arr else (b,a)); assert (v,w) in arr or (w,v) in arr
    return adj,W,pos,arr,len(ids)
HEAD=[r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}"]

# 1) labelled, out to distance 8
adj,W,pos,arr,nc=build(8); n=len(adj); K=8
lab=['1'*K,'1'*(K-1)+'0']
for i in range(2,n): w,d=W[i]; lab.append(lab[w][1:]+str(d))
assert len(set(lab))==n
X,Y=13,40
z=[complex(X*c,-Y*d) for c,d in pos]
def clear(a,b,th):
    p0,p3=z[a],z[b]; d=p3-p0; k=0.3915*abs(d); u=d/abs(d); t=cmath.exp(1j*math.radians(th))
    p1=p0+k*u*t; p2=p3-k*u/t; m=99
    for i in range(1,200):
        s=i/200; q=(1-s)**3*p0+3*s*(1-s)**2*p1+3*s*s*(1-s)*p2+s**3*p3
        for j in range(n):
            if j!=a and j!=b and abs(q-z[j])<m: m=abs(q-z[j])
    return m
T=[r"\documentclass[tikz,border=4pt]{standalone}",*HEAD,r"\begin{document}",
 rf"\begin{{tikzpicture}}[draw=neutral,text=neutral,semithick,>={{Stealth[length=2mm,width=1.5mm]}},x={X}mm,y=-{Y}mm,v/.style={{draw,circle,minimum size=11mm,inner sep=0pt,font=\ttfamily\tiny}}]"]
T+=[rf"  \node[v{',very thick' if i==1 else ''}] (n{i}) at {pos[i]} {{..{lab[i]}}};" for i in range(n)]
tight=0
for a,b in sorted(arr):
    th=0
    if clear(a,b,0)<5.8:
        th=max(range(-20,21,2),key=lambda t:(min(clear(a,b,t),5.8),-abs(t)))
        tight+=clear(a,b,th)<5.5
    bend='' if th==0 else f"bend left={th}" if th>0 else f"bend right={-th}"
    T.append(rf"  \draw[->] (n{a}) to[{bend}] (n{b});")
T+=[r"\end{tikzpicture}",r"\end{document}"]
open('A376148_limit_grid.tex','w').write('\n'.join(T)+'\n')
print("labelled",n,"nodes",len(arr),"edges",nc,"columns","tight",tight,flush=True)

# 2) dots only, out to distance 15; raw PDF operators keep TeX within memory
adj,W,pos,arr,nc=build(15); n=len(adj)
X,Y=0.8,100.0; bp=72/25.4; H=max(d for c,d in pos)
w,h=(nc-1)*X*bp+20,H*Y*bp+20
P=[(10+c*X*bp,10+(H-d)*Y*bp) for c,d in pos]
ops=["q 0.5 G 0.5 g 0.15 w 1 J"]
for a,b in sorted(arr):
    (x1,y1),(x2,y2)=P[a],P[b]; ops.append(f"{x1:.2f} {y1:.2f} m {x2:.2f} {y2:.2f} l S")
    L=math.hypot(x2-x1,y2-y1); ux,uy=(x2-x1)/L,(y2-y1)/L; tx,ty=x2-ux*2,y2-uy*2
    ops.append(f"{tx:.2f} {ty:.2f} m {tx-ux*5-uy*1.6:.2f} {ty-uy*5+ux*1.6:.2f} l {tx-ux*5+uy*1.6:.2f} {ty-uy*5-ux*1.6:.2f} l f")
for i,(x,y) in enumerate(P):
    ops.append(f"{6 if i==1 else 1.6} w {x:.2f} {y:.2f} m {x:.2f} {y:.2f} l S")
ops.append("Q")
T=[r"\documentclass{article}",rf"\usepackage[paperwidth={w:.0f}bp,paperheight={h:.0f}bp,margin=0pt]{{geometry}}",r"\pagestyle{empty}",r"\begin{document}",r"\null\vfill\noindent"]
body=[ops[0]]+ops[1:-1]+[ops[-1]]
T+=[r"\pdfliteral page{"+"\n".join(body[i:i+300])+"}%" for i in range(0,len(body),300)]
T+=[r"\end{document}"]
open('A376148_limit_full.tex','w').write('\n'.join(T)+'\n')
print("full",n,"nodes",len(arr),"edges",nc,"columns",round(w/bp),"x",round(h/bp),"mm")
