"""Reference implementation of graph unfolding U(G, r). Standard library only.

A graph is a dict {node: set_of_neighbours}. A node of U(G, r) is (vertex, depth).
"""
import sys
sys.setrecursionlimit(100_000)

POINT = {"0": set()}


def path_lengths(g, r):
    """D(v): the set of lengths of self-avoiding paths from r to v."""
    D = {v: set() for v in g}
    seen = {r}

    def go(v, d):
        D[v].add(d)
        for w in g[v]:
            if w not in seen:
                seen.add(w)
                go(w, d + 1)
                seen.discard(w)

    go(r, 0)
    return D


def unfold(g, r, D=None):
    """U(G, r): edges (u,d)-(w,d+1) for d in D(u) and w in N[u]."""
    D = D if D is not None else path_lengths(g, r)
    h = {(r, 0): set()}
    for u in g:
        for d in D[u]:
            for w in (u, *g[u]):
                a, b = (u, d), (w, d + 1)
                h.setdefault(a, set()).add(b)
                h.setdefault(b, set()).add(a)
    return h


def history(letters):
    """Yield (G_k, r_k) for an anchored history, e.g. "000000" or "011111".

    letters[0] is always 0 (the single starting vertex). The next root is the
    node (r_k, letters[k]) of G_{k+1}. A node is a nested tuple; see word().
    """
    g, r = POINT, "0"
    for k in range(len(letters)):
        yield g, r
        if k + 1 < len(letters):
            g, r = unfold(g, r), (r, int(letters[k + 1]))


def word(x):
    """The depth word of a node, as a tuple of ints."""
    out = []
    while x != "0":
        x, d = x
        out.append(d)
    return (0, *reversed(out))


def distances(g, r):
    dist, queue = {r: 0}, [r]
    for u in queue:
        for v in g[u]:
            if v not in dist:
                dist[v] = dist[u] + 1
                queue.append(v)
    return dist


def is_gap_free(D):
    """Every nonempty D(v) is {min, min+2, ..., max}."""
    return all(s == set(range(min(s), max(s) + 1, 2)) for s in D.values() if s)


def letter_rule(g, r, D, x):
    """Depths d with (x, d) a node of U(G, r), predicted from (e, l, M).

    Valid when D is gap-free and G is two-colourable.
    """
    e = distances(g, r)[x]
    out = set()
    if x == r:
        out.add(0)
    near = [max(D[u]) for u in g[x] if D[u]]
    if near:
        M = 1 + max(near)
        out |= set(range(e if x != r else 2, M + 1, 2))
    if D[x]:
        out |= set(range(e + 1, max(D[x]) + 2, 2))
    return out
