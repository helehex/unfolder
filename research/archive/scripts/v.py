exec(open('base.py').read().split("G={1:")[0])
H={(0,):set()}; r=(0,)
for k in range(2,7):
    H=unfold(H,r); r=r+(1,)
    print(k,len(H),[sum(1 for x in H if x[-1]==d) for d in range(k-1)])
