"""An independent set that bounds the longest path in the core of G_k of 0^w.

If I is independent, a path has at most |N(I)| + 1 nodes of I: after each node of I but the
last, the path steps to a neighbour, and these steps are distinct. So a path through a graph on
m nodes has at most m - |I| + |N(I)| + 1 nodes. The best I is found by `hall_set`
(unfolding/hall.mojo). The program finds it in the 2-connected core of G5 and G6
(docs/window.md), checks that it is independent, counts N(I) directly, prints the bound against
the longest path known in the core (G5: 23 edges, G6: 490), and the class sizes of the
two-colouring.

Run from research/: mojo run -I mojo mojo/check_core_obstruction.mojo
"""

from std.testing import assert_true

from unfolding.histories import stationary
from unfolding.hall import hall_set, surplus
from core_pendant import core_and_pendants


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
        var bound_nodes = core.size - s[0] + s[1] + 1
        assert_true(bound_nodes >= core_longest[k - 1] + 1)
        print("G" + String(k), "core", core.size, "classes", cls0, cls1, "| I", s[0], "N(I)", s[1],
              "| path nodes in core <=", bound_nodes, "known", core_longest[k - 1] + 1)
