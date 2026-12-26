"""Structure of the longest-path table of G6 of 0^w (docs/window.md).

Run from research/lengths: python3 core_pendant.py   (needs networkx; about a minute)

Builds G5 and G6 of 0^w with the plain rule, reads g6-stationary.txt, and prints
1. the 2-connected core and the pendant components of G5 and G6;
2. whether l(v) = l(c) + p(v) outside the core (c the attachment, p the longest path
   from c to v inside the component);
3. how many nodes of G6 have l(v) equal to the mode of their column and parity;
4. the upper bound for the size of the next graph from l and the distances.
"""
import sys
from collections import Counter, defaultdict
import networkx as nx

sys.setrecursionlimit(100000)


def path_lengths(adj, r):
    n = len(adj)
    seen = [set() for _ in range(n)]
    used = [False] * n
    used[r] = True

    def walk(v, d):
        seen[v].add(d)
        for w in adj[v]:
            if not used[w]:
                used[w] = True
                walk(w, d + 1)
                used[w] = False

    walk(r, 0)
    return seen


def unfold(names, adj, r):
    """U(G, r) with arrows forgotten; nodes named by depth words, ordered by depth then vertex."""
    D = path_lengths(adj, r)
    keys = {(r, 0)}
    for u in range(len(adj)):
        for d in D[u]:
            for w in [u] + adj[u]:
                keys.add((u, d))
                keys.add((w, d + 1))
    order = sorted(keys, key=lambda k: (k[1], k[0]))
    index = {k: i for i, k in enumerate(order)}
    new_adj = [set() for _ in order]
    for u in range(len(adj)):
        for d in D[u]:
            for w in [u] + adj[u]:
                a, b = index[(u, d)], index[(w, d + 1)]
                new_adj[a].add(b)
                new_adj[b].add(a)
    return [names[v] + "." + str(d) for v, d in order], [sorted(s) for s in new_adj]


def history(steps):
    names, adj = ["0"], [[]]
    for _ in range(steps):
        names, adj = unfold(names, adj, 0)
    return names, adj


def core_and_pendants(adj):
    g = nx.Graph()
    for u, nb in enumerate(adj):
        g.add_node(u)
        for v in nb:
            g.add_edge(u, v)
    core = set(max(nx.biconnected_components(g), key=len))
    rest = nx.Graph()
    rest.add_nodes_from(u for u in range(len(adj)) if u not in core)
    for u, nb in enumerate(adj):
        for v in nb:
            if u not in core and v not in core:
                rest.add_edge(u, v)
    comps = [set(c) for c in nx.connected_components(rest)]
    return core, comps


def main():
    names5, adj5 = history(4)
    D5 = path_lengths(adj5, 0)
    names6, adj6 = unfold(names5, adj5, 0)
    table = {}
    for line in open("g6-stationary.txt"):
        if line[0] != "#":
            w, lo, up = line.split()
            table[w] = int(lo)
    ell5 = {names5[v]: max(D5[v]) for v in range(len(names5))}

    print("1. core and pendants")
    d5 = [max(D5[v]) for v in range(len(names5))]
    core5, comps5 = core_and_pendants(adj5)
    print(f"  G5: {len(names5)} nodes, core {len(core5)}, pendant components {Counter(len(c) for c in comps5)},"
          f" core l {min(d5[v] for v in core5 if v)}..{max(d5[v] for v in core5)}, l_max {max(d5)}")
    core6, comps6 = core_and_pendants(adj6)
    l6 = [table[n] for n in names6]
    print(f"  G6: {len(names6)} nodes, core {len(core6)}, pendant components {Counter(len(c) for c in comps6)},"
          f" core l {min(l6[v] for v in core6 if v)}..{max(l6[v] for v in core6)}, l_max {max(l6)}")

    print("2. l(v) = l(c) + p(v) outside the core, G6")
    comp_of = {v: i for i, c in enumerate(comps6) for v in c}
    attach = defaultdict(set)
    for u in comp_of:
        for v in adj6[u]:
            if v in core6:
                attach[comp_of[u]].add(v)
    assert all(len(s) == 1 for s in attach.values())

    def longest(c, comp, target):
        best, used = -1, {c}

        def go(x, d):
            nonlocal best
            if x == target:
                best = max(best, d)
            for y in adj6[x]:
                if y in comp and y not in used:
                    used.add(y)
                    go(y, d + 1)
                    used.remove(y)

        go(c, 0)
        return best

    offsets = Counter()
    for v, i in comp_of.items():
        c = next(iter(attach[i]))
        offsets[l6[v] - l6[c] - longest(c, comps6[i], v)] += 1
    print("  l(v) - l(c) - p(v):", dict(offsets), "over", sum(offsets.values()), "nodes")

    print("3. columns of G6: l(u, d) against the mode of its column and parity")
    col = defaultdict(dict)
    for w, l in table.items():
        p, d = w.rsplit(".", 1)
        col[p][int(d)] = l
    e5 = {names5[v]: min(D5[v]) for v in range(len(names5))}
    exc, total, diffs = Counter(), 0, Counter()
    for p, m in col.items():
        mode = [Counter(l for d, l in m.items() if d % 2 == par).most_common(1)[0][0] for par in (0, 1)]
        diffs[mode[0] - mode[1]] += 1
        for d, l in m.items():
            total += 1
            if l != mode[d % 2]:
                exc[(d - e5[p], ell5[p] + 1 - d)] += 1
    print(f"  {total - sum(exc.values())} of {total} nodes equal their column's mode;",
          f"mode(even) - mode(odd) per column: {dict(diffs)}")
    far = [(k, v) for k, v in exc.items() if k[0] > 1 and k[1] > 3]
    print("  exceptions more than 1 above the bottom and 3 below the top (d - e, l5 + 1 - d):", far)

    print("4. upper bound for the next size: sum over u of max l(N[u]) - min e(N[u]) + 1, plus the origin")
    for steps in (2, 3, 4):
        names, adj = history(steps)
        D = path_lengths(adj, 0)
        total = 1 + sum(
            max(max(D[w]) for w in [u] + adj[u]) - min(min(D[w]) for w in [u] + adj[u]) + 1
            for u in range(len(names))
        )
        actual = len(history(steps + 1)[0])
        print(f"  G{steps + 1} -> G{steps + 2}: bound {total}, actual {actual}")


main()
