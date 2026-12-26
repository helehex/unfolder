import sys, collections, time, networkx as nx
sys.setrecursionlimit(20000)
def unfold(adj,root,D):
    ids={};A=[];P=[]
    def nid(p):
        if p not in ids: ids[p]=len(A);A.append(set());P.append(p)
        return ids[p]
    seen={root}
    def go(v,d,me):
        if d==D: return
        for w in sorted(adj[v]|{v}):
            c=nid((w,d+1));A[me].add(c);A[c].add(me)
            if w not in seen: seen.add(w);go(w,d+1,c);seen.discard(w)
    go(root,0,nid((root,0)))
    return A,P,ids
def run(k,D):
    """G_k (first node '0', next roots 01, 010, ...), rows 0..D"""
    hist=[([set()],['0'],set(),[(0,0)],0,0)]
    adj,lab,arr,pos,_,root=hist[0]
    for s in range(1,k):
        c=s%2                                  # choice made for the root of G_{s+1}: 1,0,1,0..
        A,P,ids=unfold(adj,root,D)
        order=sorted(range(len(adj)),key=lambda i:(pos[i][1],pos[i][0])); col={v:j for j,v in enumerate(order)}
        npos=[(col[v],d) for v,d in P]; nlab=[lab[v]+str(d) for v,d in P]; new=set()
        for a in range(len(A)):
            for b in A[a]:
                (v,d),(w,e)=P[a],P[b]
                if e!=d+1: continue
                if v==w or (v,w) in arr: new.add((a,b))
                else: assert (w,v) in arr; new.add((b,a))
        cols=sorted({p[0] for p in npos}); npos=[(cols.index(x),d) for x,d in npos]
        origin=ids[(root,0)]; root=ids[(root,c)]; adj,lab,arr,pos=A,nlab,new,npos
        hist.append((adj,lab,arr,pos,origin,root))
    return hist
def ball(g,R):
    adj,_,_,_,_,r=g
    G=nx.Graph((a,b) for a in range(len(adj)) for b in adj[a]); G.add_node(r)
    h=nx.ego_graph(G,r,R).copy(); d=nx.single_source_shortest_path_length(h,r)
    nx.set_node_attributes(h,d,'d'); return h
same=lambda a,b:nx.is_isomorphic(a,b,node_match=lambda x,y:x['d']==y['d'])
for R in range(1,8):
    h=run(2*R+6,R+1)
    B=[ball(g,R) for g in h]
    ok=all(same(B[-1-i],B[-3-i]) for i in range(2))
    first=next(k for k in range(1,len(B)+1) if all(same(B[j],B[j-2]) for j in range(k+1,len(B))))
    for name,g in (("after a 1 (even k)",B[-1] if len(B)%2==0 else B[-2]),("after a 0 (odd k)",B[-1] if len(B)%2 else B[-2])):
        cnt=collections.Counter(nx.get_node_attributes(g,'d').values())
        print("R",R,name,[cnt[i] for i in range(R+1)],"edges",g.number_of_edges(),"cycles",g.number_of_edges()-len(g)+1,flush=True)
    print("R",R,"period-2 stable:",ok,"from G",first,flush=True)
