import math,cmath
exec(open('five.py').read().split('# for edges that still clip')[0].split('def hits')[0])
fid=lambda i:i[:3]+i[4:]           # drop the step-2 digit from a G4 label
cols=list(dict.fromkeys(fid(i) for i in ids))
def fold(n): i,d=split(n); return (cols.index(fid(i)),d)
newE={(fold(a),fold(b)) for a,b in E}
name=lambda k:"dot*"+cols[k[0]][3:]+str(k[1])
N={fold(n) for n in pos}
both={tuple(sorted(e)) for e in newE if e[::-1] in newE}
und={tuple(sorted(e)) for e in newE}
print("cols",cols,"nodes",len(N),"edges",len(und),"conflicting",[(name(a),name(b)) for a,b in both])
pos={name(k):k for k in N}; assert len(pos)==len(N)
E={(name(a),name(b)) for a,b in newE}
def clear(a,b,t1,t2):
    z=lambda n:complex(15*pos[n][0],-15*pos[n][1])
    p0,p3=z(a),z(b); d=p3-p0; k=0.3915*abs(d); u=d/abs(d)
    p1=p0+k*u*cmath.exp(1j*math.radians(t1)); p2=p3-k*u*cmath.exp(-1j*math.radians(t2))
    m=99
    for i in range(1,300):
        s=i/300; q=(1-s)**3*p0+3*s*(1-s)**2*p1+3*s*s*(1-s)*p2+s**3*p3
        m=min([m]+[abs(q-z(n)) for n in pos if n not in (a,b)])
    return m
cand=sorted(((i,j) for i in range(-50,51,2) for j in range(-50,51,2)),key=lambda t:(abs(t[0])+abs(t[1]),abs(t[0]+t[1])))
out=open('five.py').read()
head=[r"\documentclass[tikz,border=4pt]{standalone}",r"\usetikzlibrary{arrows.meta}",r"\definecolor{neutral}{HTML}{808080}",r"\begin{document}",
 r"\begin{tikzpicture}[draw=neutral,text=neutral,semithick,>={Stealth[length=2mm,width=1.5mm]},x=15mm,y=-15mm,v/.style={draw,circle,minimum size=8.5mm,inner sep=0pt,font=\ttfamily\tiny}]"]
T=head+[rf"  \node[v{',very thick' if pos[n]==(0,0) else ''}] ({n}) at {pos[n]} {{{n}}};" for n in sorted(pos,key=lambda n:pos[n][::-1])]
done=set()
for a,b in sorted(E):
    if (b,a) in done: continue
    done.add((a,b)); style='<->' if (b,a) in E else '->'
    t=next((t for t in cand if clear(a,b,*t)>=4.6),None)
    if t is None: t=max(cand,key=lambda t:clear(a,b,*t)); print("tight",a,b,clear(a,b,*t))
    if t==(0,0): T.append(rf"  \draw[{style}] ({a}) -- ({b});")
    else:
        ang=math.degrees(math.atan2(-(pos[b][1]-pos[a][1]),pos[b][0]-pos[a][0]))
        T.append(rf"  \draw[{style}] ({a}) to[out={ang+t[0]:.0f},in={ang+180-t[1]:.0f}] ({b});")
T+=[r"\end{tikzpicture}",r"\end{document}"]
open('A376148_step5_folded.tex','w').write('\n'.join(T)+'\n')
print(len(done),sum((b,a) in E for a,b in done))
