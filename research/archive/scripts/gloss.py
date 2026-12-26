H=open('space.py').read().split('HEAD=r"""')[1].split('"""')[0]
T=[]
def edge(a,b,s=''): T.append(r"\draw[%s] (%.2f,%.2f)--(%.2f,%.2f);"%((s,)+a+b))
def dot(p,c,txt,side='right'):
    T.append(r"\fill[%s] (%.2f,%.2f) circle(0.13); \node[%s=3pt,%s] at (%.2f,%.2f) {%s};"%((c,)+p+(side,c)+p+(txt,)))
r,a,b=(7.5,4.6),(6,3.0),(9,3.0)
T.append(r"\fill[c4,opacity=0.0] (7.5,4.6) circle(0);")
edge(r,a); edge(r,b)
T.append(r"\fill[g] (7.5,4.6) circle(0.13); \node[right=9pt] at (7.5,4.6) {$r$};"); dot(a,'g','$a$','left'); dot(b,'g','$b$')
T.append(r"\draw[line width=1.8pt] (7.5,4.6) circle(0.27); \node at (7.5,5.7) {$G$ with root $r$};")
T.append(r"\draw[->,line width=1pt] (7.5,2.6)--(7.5,1.5) node[midway,right] {$U_r$};")
o,A,B=(7.5,0),(6,-1.6),(9,-1.6); s=(11,-1.6)
sa,sb,e=(4.8,-3.2),(10.2,-3.2),(7.5,-3.2)
T.append(r"\fill[c4,opacity=0.14] (7.5,0)--(6,-1.6)--(7.5,-3.2)--(9,-1.6)--cycle;")
for p,q in ((o,A),(o,B),(o,s),(A,sa),(B,sb),(A,e),(B,e)): edge(p,q)
dot(o,'c3','copy of $r$'); dot(A,'c3','copy of $a$','left'); dot(B,'c3','copy of $b$')
dot(s,'g','stay of $r$'); dot(sa,'g','stay of $a$','below'); dot(sb,'g','stay of $b$','below'); dot(e,'c2','echo of $r$','below')
T.append(r"\draw[c4,line width=0.9pt] (7.5,-3.2) circle(0.24);")
T.append(r"\node at (7.5,0.9) {$U_r(G)$};")
for y,t in ((4.6,'depth 0'),(3.0,'depth 1'),(0,'depth 0'),(-1.6,'depth 1'),(-3.2,'depth 2')): T.append(r"\node[anchor=east,font=\small] at (2.4,%.1f) {%s};"%(y,t))
y=-4.7
for x,c,t in ((1,'c3','delay 0: copy'),(4.6,'g','delay 1: stay'),(8.2,'c2','delay 2: echo')):
    T.append(r"\fill[%s] (%.1f,%.1f) circle(0.11); \node[anchor=west] at (%.1f,%.1f) {%s};"%(c,x,y,x+0.2,y,t))
T.append(r"\draw[c4,line width=0.9pt] (3,-5.5) circle(0.2); \node[anchor=west] at (3.3,-5.5) {merge};")
T.append(r"\draw[line width=1.8pt] (7,-5.5) circle(0.2); \node[anchor=west] at (7.3,-5.5) {chosen root};")
open('A376148_glossary.tex','w').write(H+'\n'.join(T)+"\n\\end{tikzpicture}\n\\end{document}\n")
