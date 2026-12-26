"""Write G_k of an anchored history for the C tools. Usage: export_history.py 000000 OUT"""
import sys
from unfolding import history

letters, out = sys.argv[1], sys.argv[2]
*_, (g, r) = history(letters)
index = {v: i for i, v in enumerate(g)}
with open(out, "w") as f:
    f.write(f"{letters} {len(g)} {index[r]}\n")
    for v in g:
        f.write(f"{len(g[v])} {' '.join(str(index[w]) for w in g[v])}\n")
