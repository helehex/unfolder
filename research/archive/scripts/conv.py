import sys, networkx as nx
sys.setrecursionlimit(10000)
def step(adj,root,n,D):
    ids={};A={}
    def nid(p):
        if p not in ids: ids[p]=len(ids); A[ids[p]]=set()
        return ids[p]
    def walk(v,d,seen):
        if d==D: return
        for w in adj[v]|{v}:
            a,b=nid((v,d)),nid((w,d+1)); A[a].add(b); A[b].add(a)
            if w not in seen: walk(w,d+1,seen|{w})
    walk(root,0,{root})
    return A,ids[(root,n)]
def ball(adj,r,R):
    g=nx.Graph((a,b) for a in adj for b in adj[a]); g.add_node(r)
    h=nx.ego_graph(g,r,R).copy(); nx.set_node_attributes(h,{v:v==r for v in h},'root'); return h
def run(adj,root,choices,R):
    K=len(choices)
    for k,n in enumerate(choices):
        rest=sum(max(c,1) for c in choices[k+1:])
        adj,root=step(adj,root,n,R+n+rest+1)
    return adj,root
graphs={'dot':{0:set()},'edge':{0:{1},1:{0}},'triangle':{0:{1,2},1:{0,2},2:{0,1}},
 'square':{0:{1,3},1:{0,2},2:{1,3},3:{0,2}},'star':{0:{1,2,3},1:{0},2:{0},3:{0}},'K4':{i:{0,1,2,3}-{i} for i in range(4)}}
R=4
ref=ball(*run(graphs['dot'],0,[1]*6,R),R)
m=lambda a,b:a['root']==b['root']
for name,g in graphs.items():
    b=ball(*run(g,0,[1]*R+[1],R),R)
    print("r1 from",name,"radius",R,"same as dot limit:",nx.is_isomorphic(b,ref,node_match=m),b.number_of_nodes(),flush=True)
for name in ('edge','triangle'):
    out=[]
    for k in range(1,4):
        A,r=run(graphs[name],0,[2]*k,2)
        out.append((len(A[r]),min(len(A[u]) for u in A[r])))
    print("r2 from",name,"(root degree, smallest neighbour degree):",out)
