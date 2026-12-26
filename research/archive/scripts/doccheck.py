exec(open('space.py').read().split("# proofs check")[0])
from networkx.algorithms.isomorphism import GraphMatcher
def has_replay(Hprev,rprev,Hcur,rcur):
    # is there a subgraph of Hcur isomorphic to Hprev with rprev -> rcur ?
    A=nx.Graph(Hprev); B=nx.Graph(Hcur)
    for x in A: A.nodes[x]['m']=int(x==rprev)
    for x in B: B.nodes[x]['m']=int(x==rcur)
    return GraphMatcher(B,A,node_match=lambda p,q:p['m']==q['m']).subgraph_is_monomorphic()
# every history root r2 on G_{k-1}, r3 on G_k
for k in (3,4):
    for i,(H,pos,_) in enumerate(states[k]):
        rprev=states[k][i][2]; prevs={(pi,r) for kk,pi,r,j in trans if kk==k-1 and j==i}
        for pi,r in prevs:
            P=states[k-1][pi][0]
            res=[(x[1],has_replay(P,r,H,x)) for x,_o in orbits(H)]
            print("G",k,"state",i,"next roots with replay:",sum(b for _,b in res),"of",len(res))
# signature theorem + folds on stationary history
exec(open('base.py').read())
for k in range(2,7):
    for a in G[k]:
        for b in G[k][a]:
            d=[y-x for x,y in zip(a,b)]; j=next(i for i,v in enumerate(d) if v)
            assert all(abs(v)==1 for v in d[j:])
print("signature ok")
def fold(g,j):
    f=lambda a:a[:j]+a[j+1:]
    return nx.Graph([(f(a),f(b)) for a in g for b in g[a] if f(a)!=f(b)])
for k in range(3,7):
    for j in range(1,k):
        F=fold(G[k],j); P=nx.Graph([(a,b) for a in G[k-1] for b in G[k-1][a]])
        print("G",k,"fold d%d"%(j+1),len(F),F.number_of_edges(),"iso to prev" if nx.is_isomorphic(F,P) else "")
