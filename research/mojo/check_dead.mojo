"""Dead nodes are an independent set, and they bound the longest path.

A node (u, d) of U(G, r) is dead when no self-avoiding path of G ends at u with length d
(only a lasso does). An edge (x, e)-(y, e+1) needs e in D(x), so a dead node has edges only to
the layer below, and only to alive nodes: the dead nodes are independent. A path then has at
most |N(dead)| + 1 dead nodes, so at most n - |dead| + |N(dead)| + 1 nodes.

Prints this bound for G_(k+1) = U(G_k, r) of 0^w against the longest path known:
0, 1, 2, 7, 24, 493 edges for G1 .. G6.
Run from research/: mojo run -I mojo mojo/check_dead.mojo
"""

from std.testing import assert_true

from unfolding.graph import unfold
from unfolding.histories import stationary


def main() raises:
    var longest = [0, 1, 2, 7, 24, 493]
    for k in range(2, 6):
        var words = List[String]()
        var res = stationary(k, words)
        var u = unfold(res[0], res[1])
        var n = u.graph.size()
        var dead = 0
        var is_nbr = List[Bool](length=n, fill=False)
        for v in range(n):
            if not u.alive[v]:
                dead += 1
                for w in u.graph.adj[v]:
                    assert_true(u.alive[w])  # dead nodes are independent
                    is_nbr[w] = True
        var nb = 0
        for v in range(n):
            if is_nbr[v]:
                nb += 1
        var bound_edges = n - dead + nb
        print("G" + String(k + 1), "nodes", n, "dead", dead, "N(dead)", nb,
              "| longest path (edges) <=", bound_edges, "known", longest[k])
        assert_true(bound_edges >= longest[k])
