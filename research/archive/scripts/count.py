src=open('grid.py').read(); exec(src[:src.index('HEAD=')])
adj,W,pos,arr,nc=build(11)
N=E=0
for d in range(11):
    n=sum(1 for p in pos if p[1]==d)
    es=[(a,b) for a,b in arr if max(pos[a][1],pos[b][1])==d]
    down=sum(pos[a][1]<pos[b][1] for a,b in es); N+=n; E+=len(es)
    print(d,n,len(es),N,E,"down",down,"up",len(es)-down)
