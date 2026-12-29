"""Without stays, from a single edge (../docs/other-rules/no-stay.md).

A walk must move at every step. This checks that every history from one edge
still reaches the small lattice L(8, 4), which the root-independent chain
L(8, 4) -> L(12, 8) -> L(40, 24) -> L(128, 64) of `rooted_growth.mojo` and the
squaring lemma then grow doubly exponentially. None of those steps uses a stay.

Run `mojo run -I experiments experiments/no_stay_start.mojo` from `research/`.
Tested with Mojo 1.3.0.
"""

from rooted_growth import has_fat_path


def paths(
    adj: List[List[Int]], v: Int, d: Int, mut free: List[Bool], mut hit: List[Bool]
):
    hit[v * len(adj) + d] = True
    for w in adj[v]:
        if free[w]:
            free[w] = False
            paths(adj, w, d + 1, free, hit)
            free[w] = True


def unfold_without_stays(adj: List[List[Int]], root: Int) -> List[List[Int]]:
    """U(G, root) where a walk may not stay. Node 0 is the origin."""
    var n = len(adj)
    var hit = List[Bool](length=n * n, fill=False)
    var free = List[Bool](length=n, fill=True)
    free[root] = False
    paths(adj, root, 0, free, hit)

    var index = List[Int](length=n * (n + 1), fill=-1)
    var out = List[List[Int]]()

    def node(v: Int, d: Int) {mut index, mut out, imm n} -> Int:
        var key = d * n + v
        if index[key] < 0:
            index[key] = len(out)
            out.append(List[Int]())
        return index[key]

    _ = node(root, 0)
    for u in range(n):
        for d in range(n):
            if not hit[u * n + d]:
                continue
            for w in adj[u]:
                var a = node(u, d)
                var b = node(w, d + 1)
                out[a].append(b)
                out[b].append(a)
    return out^


def reaches(
    g: List[List[Int]], k: Int, r: Int, mut checked: Int, mut deepest: Int
) raises -> Bool:
    """True if every history that unfolds G_k = g about r reaches L(8, 4).

    A lattice found in U(g, r) stays in every later graph, since each graph
    contains the one before. So a history is followed only until it has one.
    """
    checked += 1
    if len(g) >= 9 and has_fat_path(g, r, 8, 4, checked, 200):
        deepest = max(deepest, k + 1)
        return True
    if k >= 6:
        return has_fat_path(g, r, 8, 4, checked) and k < 7
    var next = unfold_without_stays(g, r)
    for root in range(len(next)):
        if not reaches(next, k + 1, root, checked, deepest):
            return False
    return True


def main() raises:
    var edge: List[List[Int]] = [[1], [0]]

    var g = edge.copy()
    var sizes = String(len(g))
    for _ in range(5):
        g = unfold_without_stays(g, 0)
        sizes += " " + String(len(g))
    print("sizes along the always-origin history:", sizes)

    var checked = 0
    var deepest = 0
    for r in range(len(edge)):
        if not reaches(edge, 1, r, checked, deepest):
            raise Error("some history was not settled")
    print(
        "every history from one edge has L(8, 4) by G" + String(deepest),
        "(" + String(checked) + " pairs examined)",
    )
