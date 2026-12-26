exec(open('lim.py').read().split('for R in')[0])
import collections,time
sys.setrecursionlimit(10000)
for R in range(1,15):
    A,r=G(R+3,R+1); b=ball(A,r,R)
    A2,r2=G(R+5,R+1); b2=ball(A2,r2,R)
    st=nx.is_isomorphic(b,b2,node_match=lambda x,y:x==y)
    sph=collections.Counter(int(d['d']) for _,d in b.nodes(data=True))
    print(R,b.number_of_nodes(),b.number_of_edges(),st,[sph[i] for i in range(R+1)],flush=True)
