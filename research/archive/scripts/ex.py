exec(open('base.py').read())
def depth_kids(g,a): return [b for b in g[a] if b[-1]==a[-1]+1]
def chains(g,r):   # maximal depth-increasing chains from the root
    memo={}
    def f(a):
        if a not in memo: memo[a]=sum(map(f,depth_kids(g,a))) or 1
        return memo[a]
    return f(r)
def walks(h,r):    # maximal walks of the rule in h
    def go(v,seen):
        return sum(1 if w in seen else go(w,seen|{w}) for w in h[v]|{v})
    return go(r,{r})
def stats(h,g,r):
    n=len(g); e=sum(map(len,g.values()))//2
    par={b:sum(1 for a in g[b] if a[-1]==b[-1]-1) for b in g}
    live=[a for a in g if depth_kids(g,a)]
    return dict(n=n,e=e,rank=e-n+1,ORnodes=sum(p>1 for p in par.values()),maxpar=max(par.values()),live=len(live),shadows=len(h),
                maxlivepershadow=max(sum(1 for a in live if a[:-1]==v) for v in h))
for name,pick in (("r0",lambda r:r+(0,)),("r1",lambda r:r+(1,))):
    H={1:{(0,):set()}}; r=(0,)
    for k in range(2,7):
        H[k]=unfold(H[k-1],r); root=r+(0,)
        s=stats(H[k-1],H[k],root)
        if k<=6: print(name,"G",k,s,"walks",walks(H[k-1],r),"chains",chains(H[k],root))
        r=pick(r)
# tree formula check on every root of small random trees
import random
for t in range(300):
    n=random.randint(1,8); T={(i,):set() for i in range(n)}
    for i in range(1,n):
        j=random.randrange(i); T[(i,)].add((j,)); T[(j,)].add((i,))
    r=(random.randrange(n),); U=unfold(T,r)
    i=sum(1 for v in T if len(T[v])>(0 if v==r else 1)); E=sum(map(len,U.values()))//2
    assert len(U)==2*n+i and E==3*n-2
print("tree formula ok")
print("---all prefixes")
def phantom(h,g,r,hr):
    real=set()
    def go(v,d,seen,pre):
        real.add(pre)
        if d and v in pre_set(pre): return
        for w in h[v]|{v}:
            if w in seen: real.add(pre+(w+(d+1,),))
            else: go(w,d+1,seen|{w},pre+(w+(d+1,),))
    pre_set=lambda pre:()
    go(hr,0,{hr},(r,))
    ch=[]
    def c(p):
        ch.append(p)
        for b in depth_kids(g,p[-1]): c(p+(b,))
    c((r,)); return len(real),len(ch),sorted([p for p in ch if p not in real],key=lambda p:(len(p),p))
for name,pick in (("r0",lambda r:r+(0,)),("r1",lambda r:r+(1,))):
    H={1:{(0,):set()}}; r=(0,)
    for k in range(2,6):
        H[k]=unfold(H[k-1],r)
        a,b,ph=phantom(H[k-1],H[k],r+(0,),r); print(name,k,a,b,len(ph),[' '.join(map(lab,p)) for p in ph[:3]])
        r=pick(r)
