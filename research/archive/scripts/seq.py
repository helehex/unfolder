import sys
sys.setrecursionlimit(20000)
CAP=3_000_000
def unfold(adj,root):
    A={};cnt=[0]
    def go(v,m,seen):
        a=v+str(m) if len(str(m))==1 else v+f"({m})"
        A.setdefault(a,set())
        for w in adj[v]|{v}:
            cnt[0]+=1
            if cnt[0]>CAP: raise OverflowError
            b=w+str(m+1) if m+1<10 else w+f"({m+1})"
            A[a].add(b); A.setdefault(b,set()).add(a)
            if w not in seen: go(w,m+1,seen|{w})
    go(root,0,{root})
    return A
G={'0':set()}
for k in range(2,9):
    r_prev={2:'0',3:'00'}.get(k,'0'+'1'*(k-3)+'2')
    try: G=unfold(G,r_prev)
    except OverflowError: print(k,"cap reached");break
    r='00' if k==2 else '0'+'1'*(k-2)+'2'; x='0'+'1'*(k-1)
    assert r in G and x in G
    hub=x if k>2 else '01'
    print(f"G{k}: nodes {len(G)} root {r} root-degree {len(G[r])} neighbour {sorted(G[r])} its degree {len(G[hub])} neighbour degrees {sorted(len(G[u]) for u in G[hub])} min other degree {min(len(G[u]) for u in G if len(G[u])>1) if k>2 else '-'}",flush=True)
