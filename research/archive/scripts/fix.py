s=open('five.py').read()
s=s.replace('out=[r"\\documentclass','''import math,cmath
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
out=[r"\\documentclass''',1)
s=s.replace("""{',bend left=12' if (a,b) in bad else ''}""","""{f',bend left={bend[(a,b)]}' if bend[(a,b)]>0 else f',bend right={-bend[(a,b)]}' if bend[(a,b)]<0 else ''}""")
open('five.py','w').write(s)
