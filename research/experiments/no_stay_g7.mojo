"""|G'7| of the always-origin history without stays, from one edge (../docs/other-rules/no-stay.md).

G'6 has 91 vertices, too many for an exhaustive search for paths. A seeded
random search finds paths, which gives a lower bound; distance, parity and
colour counting give an upper bound.

Run `mojo run -I mojo -I experiments experiments/no_stay_g7.mojo` from
`research/`. Tested with Mojo 1.3.0.
"""

from unfolding.graph import Graph, path_lengths, unfold_without_stays
from unfolding.store import search
from rooted_growth import walk, Random


def size_without_stays(g: Graph, hit: List[Bool]) -> Int:
    """|U'(G, root)| = 1 + the sum over x of the size of the union of D(u) over
    the neighbours u of x."""
    var n = g.size()
    var nodes = 1
    for x in range(n):
        for d in range(n):
            for u in g.adj[x]:
                if hit[u * n + d]:
                    nodes += 1
                    break
    return nodes


def main() raises:
    var g = Graph(2)
    g.add_edge(0, 1)
    for k in range(1, 6):
        var lengths = path_lengths(g, 0)
        var longest = 0
        var total = 0
        for row in lengths:
            for d in range(len(row)):
                if row[d]:
                    longest = max(longest, d)
                    total += 1
        print("G'" + String(k), "vertices", g.size(), " longest path from the origin", longest, " lengths", total)
        g = unfold_without_stays(g, 0).graph.copy()

    var n = g.size()
    var rng = Random(7)
    var hit = List[Bool](length=n * n, fill=False)
    var free = List[Bool](length=n, fill=True)
    free[0] = False
    for attempt in range(1, 100_001):
        var budget = 40 * n
        walk(g.adj, 0, 0, attempt % 2 == 0, free, hit, budget, rng)
    var longest = 0
    var found = 0
    for i in range(n * n):
        if hit[i]:
            longest = max(longest, i % n)
            found += 1
    # what distance, parity and colour counting leave possible
    var bounds = search(g, 0, 1)
    var possible = List[Bool](length=n * n, fill=False)
    for i in range(n * n):
        possible[i] = hit[i] or bounds.found[i] or bounds.open[i]
    var low = size_without_stays(g, hit)
    var high = size_without_stays(g, possible)
    print("G'6 vertices", n, " longest path found", longest, " lengths found", found)
    print("|G'7| between", low, "and", high)
