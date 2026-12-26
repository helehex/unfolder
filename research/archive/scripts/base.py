import sys, math, itertools
sys.setrecursionlimit(20000)
def unfold(adj,root):
    A={}
    def go(v,d,seen):
        a=v+(d,); A.setdefault(a,set())
        for w in adj[v]|{v}:
            b=w+(d+1,); A[a].add(b); A.setdefault(b,set()).add(a)
            if w not in seen: go(w,d+1,seen|{w})
    go(root,0,{root}); return A
G={1:{(0,):set()}}; arr={1:set()}
for k in range(2,7):
    G[k]=unfold(G[k-1],(0,)*(k-1)); arr[k]=set()
    for a in G[k]:
        for b in G[k][a]:
            if b[-1]!=a[-1]+1: continue
            v,w=a[:-1],b[:-1]
            arr[k].add((a,b) if v==w or (v,w) in arr[k-1] else (b,a))
lab=lambda p:''.join(map(str,p))
