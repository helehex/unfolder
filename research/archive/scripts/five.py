exec(open('t.py').read())            # rebuilds G1-G4 layouts and arrow directions D
prevpos={n:(None) for n in P[3]}
# G4 grid reading order: by depth, then column
ids3=sorted(P[2],key=lambda n:(int(n[-1]),sorted(P[1],key=lambda m:int(m[-1])).index(n[:-1])))
ids=sorted(P[3],key=lambda n:(int(n[-1]),ids3.index(n[:-1])))
A=G[4][0]; prev=D[3]
def split(n):
    hits=[i for i in ids if n.startswith(i) and n[len(i):].isdigit()]
    assert len(hits)==1,n
    return hits[0],int(n[len(hits[0]):])
pos={n:(ids.index(split(n)[0]),split(n)[1]) for n in A}
assert len(set(pos.values()))==len(pos)==59
E=set()
for a in A:
    for b in A[a]:
        (ia,da),(ib,db)=split(a),split(b)
        assert abs(da-db)==1
        if ia==ib: E.add((a,b) if da<db else (b,a))
        else:
            assert (ia,ib) in prev or (ib,ia) in prev
            E.add((a,b) if (ia,ib) in prev else (b,a))
assert len(E)==79
def hits(a,b):
    (x1,y1),(x2,y2)=pos[a],pos[b]; L2=(x2-x1)**2*225+(y2-y1)**2*225
    r=[]
    for n,(x,y) in pos.items():
        if n in (a,b): continue
        t=((x-x1)*(x2-x1)+(y-y1)*(y2-y1))*225/L2
        dist=15*((x-x1-t*(x2-x1))**2+(y-y1-t*(y2-y1))**2)**.5
        if 0<t<1 and dist<4.6: r.append(n)
    return r
bad={e:hits(*e) for e in E if hits(*e)}
print("depth max",max(y for x,y in pos.values()),"collisions",bad,"up",sum(pos[a][1]>pos[b][1] for a,b in E))
import math,cmath
def clear(a,b,th):
    z=lambda n:complex(15*pos[n][0],-15*pos[n][1])
    p0,p3=z(a),z(b); d=p3-p0; k=0.3915*abs(d); u=d/abs(d); t=math.radians(th)
    p1=p0+k*u*cmath.exp(1j*t); p2=p3-k*u*cmath.exp(-1j*t)
    m=99
    for i in range(1,400):
        s=i/400; q=(1-s)**3*p0+3*s*(1-s)**2*p1+3*s*s*(1-s)*p2+s**3*p3
        m=min([m]+[abs(q-z(n)) for n in pos if n not in (a,b)])
    return m
bend={}
for e in E:
    c=[th for th in sorted(range(-45,46),key=abs) if clear(*e,th)>=5.0]
    bend[e]=c[0] if c else max(range(-45,46),key=lambda th:clear(*e,th))
print("worst",min(clear(*e,bend[e]) for e in E),"curved",sum(v!=0 for v in bend.values()),max(map(abs,bend.values())))
out=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
 r"\begin{tikzpicture}[draw=neutral,text=neutral,semithick,>={Stealth[length=2mm,width=1.5mm]},x=15mm,y=-15mm,v/.style={draw,circle,minimum size=8.5mm,inner sep=0pt,font=\ttfamily\tiny}]"]
out+=[rf"  \node[v{',very thick' if pos[n]==(0,0) else ''}] ({n}) at {pos[n]} {{{n}}};" for n in sorted(pos,key=lambda n:pos[n][::-1])]
out+=[rf"  \draw[->{f',bend left={bend[(a,b)]}' if bend[(a,b)]>0 else f',bend right={-bend[(a,b)]}' if bend[(a,b)]<0 else ''}] ({a}) to ({b});" for a,b in sorted(E)]
out+=[r"\end{tikzpicture}",r"\end{document}"]
open('A376148_arrows_step5.tex','w').write('\n'.join(out)+'\n')
print([(e,bend[e],round(clear(*e,bend[e]),1)) for e in E if clear(*e,bend[e])<5])

# for edges that still clip a node: choose the two end angles independently
def clear2(a,b,t1,t2):
    z=lambda n:complex(15*pos[n][0],-15*pos[n][1])
    p0,p3=z(a),z(b); d=p3-p0; k=0.3915*abs(d); u=d/abs(d)
    p1=p0+k*u*cmath.exp(1j*math.radians(t1)); p2=p3-k*u*cmath.exp(-1j*math.radians(t2))
    m=99
    for i in range(1,200):
        s=i/200; q=(1-s)**3*p0+3*s*(1-s)**2*p1+3*s*s*(1-s)*p2+s**3*p3
        m=min([m]+[abs(q-z(n)) for n in pos if n not in (a,b)])
    return m
tex=open('A376148_arrows_step5.tex').read().split('\n')
for a,b in E:
    if clear(a,b,bend[(a,b)])>=4.6: continue
    best=None
    for t1,t2 in sorted(((i,j) for i in range(-50,51,2) for j in range(-50,51,2)),key=lambda t:abs(t[0])+abs(t[1])):
        if clear2(a,b,t1,t2)>=4.6: best=(t1,t2);break
    print(a,b,best)
    if not best: continue
    d=complex(15*(pos[b][0]-pos[a][0]),-15*(pos[b][1]-pos[a][1])); ang=math.degrees(cmath.phase(d))
    for k,l in enumerate(tex):
        if l.startswith(r"  \draw") and f"({a}) to" in l and l.endswith(f"({b});"):
            tex[k]=rf"  \draw[->] ({a}) to[out={ang+best[0]:.0f},in={ang+180-best[1]:.0f}] ({b});"
open('A376148_arrows_step5.tex','w').write('\n'.join(tex))
