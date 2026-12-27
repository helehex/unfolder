"""Assemble g6-stationary.txt: a lower and an upper bound on the longest path
from the root to every node of G6 (history 0^w). Needs networkx.

Lower bounds come from the saved paths, each checked here against the reference
unfolding. Upper bounds come from the certificates of upper.py. Outside the
main block both are carried along the only way in: D(v) = D(c) + D_B(c, v).

Usage, from research/: python3 lengths/table.py [FOUND]

FOUND is the output of mojo/search_g6.mojo. With it, also check that every
length from dist(v) to the lower bound was found, so that D(v) has no hole
below it (`mojo run tasks.mojo lengths` does both steps).
"""
import gzip
import json
import sys

import networkx as nx

sys.path[:0] = ["src", "lengths"]
from check_upper import check  # noqa: E402
from unfolding import history, word  # noqa: E402

*_, (g, root) = history("000000")
name = {x: ".".join(map(str, word(x))) for x in g}
# Node numbers are the colex order of depth words.
numbered = [name[x] for x in sorted(g, key=lambda x: word(x)[::-1])]
G = nx.Graph([(name[u], name[v]) for u in g for v in g[u]])
r = name[root]
dist = nx.single_source_shortest_path_length(G, r)
block = max(nx.biconnected_components(G), key=len)

lower = {r: 0}
with gzip.open("witnesses/g6-stationary-ends.paths.gz", "rt") as f:
    for line in f:
        path = [numbered[int(i)] for i in line.split()]
        assert path[0] == r and len(set(path)) == len(path)
        assert all(G.has_edge(a, b) for a, b in zip(path, path[1:]))
        lower[path[-1]] = max(lower.get(path[-1], 0), len(path) - 1)

with open("lengths/upper-global.json") as f:
    proof = json.load(f)
assert {frozenset(e) for e in proof["edges"]} == {frozenset(e) for e in G.subgraph(block).edges}
everywhere = check(proof["edges"], r, None, (proof["K"], proof["rows"]))
assert proof["root"] == r and everywhere == proof["bound"]
with open("lengths/g6-stationary-node-bounds.txt") as f:
    single = {v: int(u) for v, u in map(str.split, f)}


def floor(u, v):
    """Lengths at v have the parity of dist(r, v)."""
    return u - (u - dist[v]) % 2


upper = {v: floor(min(everywhere, single.get(v, everywhere)), v) for v in block}
upper[r] = 0

# Everything hanging off the main block, by exact enumeration from where it hangs.
outside = G.copy()
outside.remove_edges_from(G.subgraph(block).edges)
for c in block:
    hanging = nx.node_connected_component(outside, c)
    if len(hanging) == 1:
        continue
    assert hanging & block == {c}
    for v in hanging - {c}:
        lengths = [len(p) - 1 for p in nx.all_simple_paths(outside, c, v)]
        lower[v] = max(lower.get(v, 0), lower[c] + max(lengths))
        upper[v] = upper[c] + max(lengths)

assert set(lower) == set(upper) == set(G)
assert all(lower[v] <= upper[v] and (upper[v] - lower[v]) % 2 == 0 for v in G)
with open("lengths/g6-stationary.txt", "w") as f:
    f.write("# G6 of 0^w: node (depth word), then lower and upper bound on the longest path from the root.\n")
    f.write("# D(v) holds dist(v), dist(v)+2, ..., lower; nothing above upper.\n")
    for v in numbered:
        f.write(f"{v} {lower[v]} {upper[v]}\n")

if len(sys.argv) > 1:
    with open(sys.argv[1]) as f:
        found = {a[0]: set(map(int, a[1:])) for a in map(str.split, f)}
    missing = sum(len(set(range(dist[v], lower[v] + 1, 2)) - found[v]) for v in G)
    assert not missing, f"{missing} lengths below the lower bounds were not found"
    print("every length up to the lower bounds is witnessed")

top = max(lower.values()), max(upper.values())
print("longest path: at least", top[0], "at most", top[1])
open_ = {v: (lower[v], upper[v]) for v in G if lower[v] < upper[v]}
print("exact at", len(G) - len(open_), "of", len(G), "nodes; open:", open_)
print("gap-free: proved" if all(u - l <= 2 for l, u in open_.values()) else "gap-free: not decided")
spread = {}
for v in G:
    key = (top[0] - upper[v], top[0] - lower[v])
    spread[key] = spread.get(key, 0) + 1
print("distance below the maximum (at least, at most): nodes")
for key in sorted(spread):
    print("  ", key, spread[key])
