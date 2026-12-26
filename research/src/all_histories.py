"""Write every (graph, root) pair with graph G1..G5 of any history, up to
isomorphism, for search/gapfree.c. Needs networkx. Usage: all_histories.py OUT"""
import sys
import networkx as nx
from unfolding import POINT, unfold


def to_nx(g):
    return nx.Graph({u: list(vs) for u, vs in g.items()}) if any(g.values()) else nx.empty_graph(list(g))


def marked(h, r):
    h = h.copy()
    nx.set_node_attributes(h, {x: x == r for x in h}, "root")
    return h


def root_orbits(g):
    h, reps = to_nx(g), []
    for v in g:
        a = marked(h, v)
        if not any(nx.is_isomorphic(a, b, node_match=lambda p, q: p["root"] == q["root"]) for _, b in reps):
            reps.append((v, a))
    return [v for v, _ in reps]


def dump(f, tag, g, r):
    index = {v: i for i, v in enumerate(g)}
    f.write(f"{tag} {len(g)} {index[r]}\n")
    for v in g:
        f.write(f"{len(g[v])} {' '.join(str(index[w]) for w in g[v])}\n")


with open(sys.argv[1], "w") as f:
    level = [POINT]
    for k in range(1, 6):
        nxt = []
        for i, g in enumerate(level):
            for r in root_orbits(g):
                dump(f, f"G{k}.{i}", g, r)
                if k < 5:
                    h = unfold(g, r)
                    if not any(nx.is_isomorphic(to_nx(h), to_nx(m)) for m in nxt):
                        nxt.append(h)
        print(f"G{k}: {len(level)} graphs", file=sys.stderr)
        level = nxt
