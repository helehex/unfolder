exec(open('loc.py').read().split('for R in range(1,8)')[0])
h=run(11,5); b=[ball(g,4) for g in h]
print("G8 vs G10:",same(b[7],b[9]),len(b[7]),"| G9 vs G11:",same(b[8],b[10]),len(b[8]),b[8].number_of_edges(),"| G7 vs G9:",same(b[6],b[8]))
