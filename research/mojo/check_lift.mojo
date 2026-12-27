"""Lifting an independent set of G to U(G, r) (docs/window.md, "Lifting").

For S independent in a two-coloured G, I_S = the live nodes (u, d), u in S, d in D(u), is
independent in U, and each has a leaf (u, d + 1), the stay. Without these leaves, a path of U
has at most |L| + 1 nodes of I_S in U minus its leaves (L = the other neighbours of I_S), so
at most (|U| - leaves) - |I_S| + |L| + 1 nodes there, and two leaves more at the ends. This compares that bound for two choices of S against the
longest path of G_(k+1) of 0^w (known: 2, 7, 24, 493 edges for G4..G6 from G3..G5 as input).

Run from research/: mojo run -I mojo mojo/check_lift.mojo
"""

from std.testing import assert_true

from unfolding.graph import Graph, unfold
from unfolding.histories import stationary
from unfolding.hall import hall_set, surplus


def lifted(g: Graph, r: Int, s: List[Bool], name: String, known_edges: Int) raises:
    var u = unfold(g, r)
    var n = u.graph.size()
    var in_i = List[Bool](length=n, fill=False)
    var size_i = 0
    for x in range(n):
        if s[u.vertex[x]] and u.alive[x] and len(u.graph.adj[x]) > 1:
            in_i[x] = True
            size_i += 1
    var nbr = List[Bool](length=n, fill=False)
    for x in range(n):
        if in_i[x]:
            var leaves = 0
            for y in u.graph.adj[x]:
                assert_true(not in_i[y])  # independent
                if len(u.graph.adj[y]) == 1:
                    leaves += 1
                else:
                    nbr[y] = True
            assert_true(leaves >= 1)  # the stay (u, d+1)
    var size_l = 0
    for x in range(n):
        if nbr[x]:
            size_l += 1
    var leaves_total = 0
    for x in range(n):
        if len(u.graph.adj[x]) == 1:
            leaves_total += 1
    # path nodes <= (|U| - leaves) - |I_S| + |L| + 1, plus the two leaves a path may end on
    var bound_edges = (n - leaves_total) - size_i + size_l + 1 + 2 - 1
    print(name, "| nodes", n, "I_S", size_i, "L", size_l, "| longest path (edges) <=", bound_edges, "known", known_edges)
    assert_true(bound_edges >= known_edges)


def main() raises:
    var known = [0, 1, 2, 7, 24, 493]
    for k in range(3, 6):
        var words = List[String]()
        var res = stationary(k, words)
        ref g = res[0]
        var n = g.size()
        # S = the dead nodes of G_k, an independent set
        var pw = List[String]()
        var prev = stationary(k - 1, pw)
        var alive = unfold(prev[0], prev[1]).alive.copy()
        var dead = List[Bool](length=n, fill=False)
        for v in range(n):
            dead[v] = not alive[v]
        lifted(g, res[1], dead, "G" + String(k + 1) + " from dead(G" + String(k) + ")", known[k])
        # S = the Hall set of all of G_k
        var all = List[Bool](length=n, fill=True)
        var hs = hall_set(g, all)
        var sr = surplus(g, all, hs)
        assert_true(sr[2])
        lifted(g, res[1], hs, "G" + String(k + 1) + " from Hall(G" + String(k) + ") |S|=" + String(sr[0]) + " |N(S)|=" + String(sr[1]), known[k])
