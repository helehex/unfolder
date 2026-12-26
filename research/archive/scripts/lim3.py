exec(open('lim.py').read().split('for R in')[0])
import collections,time
sys.setrecursionlimit(10000)
for R in range(5,13):
    t=time.time()
    A,r=G(R+2,R+1); b=ball(A,r,R)
    sph=collections.Counter(int(d['d']) for _,d in b.nodes(data=True))
    print(R,b.number_of_nodes(),b.number_of_edges(),[sph[i] for i in range(R+1)],round(time.time()-t,1),flush=True)
