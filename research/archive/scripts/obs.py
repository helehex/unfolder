exec(open('base.py').read())
for k in range(1,7):
    g=G[k]; n=len(g); e=len(arr[k])
    back=sum(a[-1]>b[-1] for a,b in arr[k])
    ok=None
    if k<6:
        emb={p:p+(p[-1],) for p in g}                  # append the last digit again
        big=G[k+1]; img=set(emb.values())
        ok=img<=set(big) and all({emb[q] for q in g[p]}==big[emb[p]]&img for p in g)
    # diamonds: (w,m) with two different neighbours reachable one step further
    print(k,"nodes",n,"edges",e,"cycle rank",e-n+1,"root degree",len(g[(0,)*k]),"backward arrows",back,"max depth",max(p[-1] for p in g),"induced copy in next:",ok)
