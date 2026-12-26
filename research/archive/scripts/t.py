# hand-placed layouts; y = -(distance from root)
P=[
 {'dot':(0,0)},
 {'dot0':(0,0),'dot1':(0,-1.6)},
 {'dot00':(0,0),'dot01':(-1.4,-1.6),'dot11':(1.4,-1.6),'dot02':(0,-3.2),'dot12':(2.8,-3.2)},
 {'dot000':(0,0),
  'dot001':(-3,-1.8),'dot011':(0,-1.8),'dot111':(3,-1.8),
  'dot012':(-2.2,-3.6),'dot002':(0,-3.6),'dot022':(2.2,-3.6),'dot112':(4.4,-3.6),'dot122':(6.6,-3.6),
  'dot023':(1.2,-5.4),'dot113':(4.4,-5.4),'dot123':(6.6,-5.4)},
]
L=[
 [],
 [('dot0','dot1')],
 [('dot00','dot01'),('dot00','dot11'),('dot02','dot11'),('dot11','dot12')],
 [('dot000','dot001'),('dot000','dot011'),('dot000','dot111'),('dot002','dot011'),('dot002','dot111'),('dot011','dot012'),('dot022','dot023'),('dot022','dot111'),('dot022','dot113'),('dot111','dot112'),('dot111','dot122'),('dot113','dot122'),('dot122','dot123')],
]
assert [len(p) for p in P]==[1,2,5,12]
exec(open('g.py').read().replace('print(','(lambda *a:None)('))
for (A,r),p,e in zip(G,P,L):
    assert set(A)==set(p)
    got={tuple(sorted((a,b))) for a in A for b in A[a]}; want={tuple(sorted(x)) for x in e}
    if got!=want: raise SystemExit(f"missing {got-want} extra {want-got}")
out=[r"\documentclass[tikz,border=8pt]{standalone}",r"\begin{document}"]
for i,(p,e) in enumerate(zip(P,L),1):
    out+=[r"\begin{tikzpicture}[v/.style={draw,circle,minimum size=13mm,inner sep=1pt,font=\ttfamily\footnotesize}]"]
    out+=[rf"  \node[v{',very thick,fill=black!10' if min(p,key=len)==n and p[n]==(0,0) else ''}] ({n}) at ({x},{y}) {{{n}}};" for n,(x,y) in p.items()]
    out+=[rf"  \draw ({a}) -- ({b});" for a,b in e]
    s='' if len(p)==1 else 's'
    out+=[rf"  \node[above=4mm] at (current bounding box.north) {{$G_{i}$: $a({i})={len(p)}$ node{s}}};",r"\end{tikzpicture}"]
out+=[r"\end{document}"]
open('A376148_unfoldings.tex','w').write('\n'.join(out)+'\n')

# (id, depth) grid: id = label minus last digit (column), depth = last digit (row, downward)
out=[r"\documentclass[tikz,border=4pt]{standalone}",r"\begin{document}"]
ids=['']
for i,(p,e) in enumerate(zip(P,L),1):
    pos={n:((ids.index(n[:-1]),int(n[-1])) if i>1 else (0,0)) for n in p}
    assert len(set(pos.values()))==len(pos)
    # no edge may run through a third node
    for a,b in e:
        (x1,y1),(x2,y2)=pos[a],pos[b]
        for n,(x,y) in pos.items():
            if n not in (a,b) and (x2-x1)*(y-y1)==(y2-y1)*(x-x1) and min(x1,x2)<=x<=max(x1,x2) and min(y1,y2)<=y<=max(y1,y2):
                raise SystemExit(f"G{i}: {a}-{b} hits {n}")
    out+=[r"\begin{tikzpicture}[x=15mm,y=-15mm,v/.style={draw,circle,minimum size=8.5mm,inner sep=0pt,font=\ttfamily\tiny}]"]
    out+=[rf"  \node[v{',very thick' if pos[n]==(0,0) else ''}] ({n}) at {pos[n]} {{{n}}};" for n in p]
    out+=[rf"  \draw ({a}) -- ({b});" for a,b in e]
    out+=[r"\end{tikzpicture}"]
    ids=sorted(p,key=lambda n:(pos[n][1],pos[n][0]))
out+=[r"\end{document}"]
open('A376148_grid.tex','w').write('\n'.join(out)+'\n')

# arrows: same id -> increasing depth; different ids -> direction of that edge in the previous graph
src=open('A376148_grid.tex').read().split('\n')
prev=set(); D=[]
for e in L:
    cur=set()
    for a,b in e:
        ia,ib=a[:-1],b[:-1]
        if ia==ib: s,t=sorted((a,b),key=lambda n:int(n[-1]))
        elif (ia,ib) in prev: s,t=a,b
        else:
            assert (ib,ia) in prev,(a,b); s,t=b,a
        cur.add((s,t))
    D.append(cur); prev=cur
    print(sorted(cur))
i=-1; out=[]
for line in src:
    if line.startswith(r"\begin{tikzpicture}"):
        i+=1
        line=line.replace("[x=15mm",r"[draw=neutral,text=neutral,semithick,>={Stealth[length=2mm,width=1.5mm]},x=15mm")
    if line.startswith(r"  \draw"):
        a,b=line.split('(')[1].split(')')[0], line.split('(')[2].split(')')[0]
        s,t=(a,b) if (a,b) in D[i] else (b,a)
        line=rf"  \draw[->] ({s}) -- ({t});"
    if line==r"\begin{document}":
        out+=[r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}"]
    out.append(line)
open('A376148_arrows.tex','w').write('\n'.join(out))
