exec(open('multi.py').read().split("states={1")[0])
import collections, time
h=lambda H: nx.weisfeiler_lehman_graph_hash(H,iterations=8,digest_size=16)
def relabel(H): return nx.convert_node_labels_to_integers(H,label_attribute='l')
def roots(H):   # one root per symmetry class, fast: bucket by marked hash, confirm with VF2
    buckets=collections.defaultdict(list); reps=[]
    for v in H:
        a=H.copy(); nx.set_node_attributes(a,{x:str(int(x==v)) for x in a},'m')
        k=nx.weisfeiler_lehman_graph_hash(a,node_attr='m',iterations=6)
        if not any(nx.is_isomorphic(a,b,node_match=lambda p,q:p['m']==q['m']) for b in buckets[k]):
            buckets[k].append(a); reps.append(v)
    return reps
G=nx.Graph(); G.add_node(0); level=[G]
for k in range(2,7):
    t=time.time(); new=[]; n=0; seen=set(); 
    for H in level:
        for r in roots(H):
            N=relabel(unfold(H,r)); n+=1; seen.add(h(N))
            if k<6: new.append(N)
    print("G",k,"choices",n,"distinct fingerprints",len(seen),round(time.time()-t,1),flush=True)
    level=new
