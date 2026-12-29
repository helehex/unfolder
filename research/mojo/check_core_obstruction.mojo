"""An independent set that bounds the longest path in the core of G_k of 0^w.

If I is independent, a path has at most |N(I)| + 1 nodes of I: after each node of I but the
last, the path steps to a neighbour, and these steps are distinct. So a path through a graph on
m nodes has at most m - |I| + |N(I)| + 1 nodes. The best I is found by `hall_set`
(unfolding/hall.mojo). The program finds it in the 2-connected core of G5 and G6
(docs/paths/window.md), checks that it is independent, counts N(I) directly, prints the bound against
the longest path known in the core (G5: 23 edges, G6: 490), and the class sizes of the
two-colouring.

The core is bipartite, so |core| - |I| + |N(I)| = 2 m with m the size of its largest matching
(Konig), and the bound is 2 m + 1. For G6 it also checks that I is the core nodes over a set
of columns of G5 (34 columns, independent, 25 neighbours, so a largest independent set of G5),
the counts by depth, and the dead nodes in I.

Run from research/: mojo run -I mojo mojo/check_core_obstruction.mojo
"""

from std.testing import assert_true

from unfolding.graph import unfold
from unfolding.histories import stationary
from unfolding.hall import hall_set, surplus
from core_pendant import core_and_pendants


def columns(words: List[String], inside: List[Bool], in_i: List[Bool]) raises:
    """I against the columns of G5, depth and dead nodes."""
    var words5 = List[String]()
    var five = stationary(5, words5)
    ref g5 = five[0]
    var alive = unfold(g5, five[1]).alive.copy()  # node i of U(G5) is node i of G6
    var column = Dict[String, Int]()
    for u in range(g5.size()):
        column[words5[u]] = u
    var s = List[Bool](length=g5.size(), fill=False)
    var over = List[Int]()
    var per_i = List[Int](length=26, fill=0)
    var dead = 0
    for v in range(len(words)):
        var cut = words[v].rfind(".").value()
        var u = column[String(words[v][byte = :cut])]
        over.append(u)
        if in_i[v]:
            s[u] = True
            per_i[atol(String(words[v][byte = cut + 1 :]))] += 1
            if not alive[v]:
                dead += 1
    for v in range(len(words)):
        if inside[v] and s[over[v]]:
            assert_true(in_i[v])  # no column is split
    var every = List[Bool](length=g5.size(), fill=True)
    var c = surplus(g5, every, s)
    assert_true(c[2])
    assert_true(c[0] == 34 and c[1] == 25 and dead == 13)
    var best = surplus(g5, every, hall_set(g5, every))
    assert_true(best[0] - best[1] == c[0] - c[1])  # no independent set of G5 has more
    for d in range(7, 22):
        assert_true(per_i[d] == (18 if d % 2 == 1 else 16))
    print("G6 I = core over", c[0], "columns of G5 with", c[1], "neighbours | dead in I", dead)


def main() raises:
    var core_longest = [0, 0, 0, 0, 23, 490]
    for k in range(5, 7):
        var words = List[String]()
        var res = stationary(k, words)
        ref g = res[0]
        var core = core_and_pendants(g)
        var colour = List[Int](length=g.size(), fill=-1)
        colour[0] = 0
        var queue: List[Int] = [0]
        var head = 0
        while head < len(queue):
            var x = queue[head]
            head += 1
            for w in g.adj[x]:
                if colour[w] < 0:
                    colour[w] = 1 - colour[x]
                    queue.append(w)
        var cls0 = 0
        var cls1 = 0
        for v in range(g.size()):
            if core.inside[v]:
                if colour[v] == 0:
                    cls0 += 1
                else:
                    cls1 += 1
        var in_i = hall_set(g, core.inside)
        var s = surplus(g, core.inside, in_i)
        assert_true(s[2])
        # N(I) is the rest of the core: a vertex cover of m = |N(I)| plus matched leftovers.
        var matching_size = (core.size - s[0] + s[1]) // 2
        assert_true((core.size - s[0] + s[1]) % 2 == 0)
        if k == 6:
            columns(words, core.inside, in_i)
        var bound_nodes = core.size - s[0] + s[1] + 1
        assert_true(bound_nodes >= core_longest[k - 1] + 1)
        print("G" + String(k), "core", core.size, "classes", cls0, cls1, "| I", s[0], "N(I)", s[1],
              "| matching", matching_size, "| path nodes in core <=", bound_nodes, "known", core_longest[k - 1] + 1)
