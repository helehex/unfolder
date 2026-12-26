"""The fast exact solver agrees with plain enumeration on two histories to G5.

Run from research/: mojo run -I mojo mojo/test_lengths.mojo
src/check_lengths.py compares on many more graphs, against the Python reference.
"""

from std.testing import assert_equal

from unfolding.graph import Graph, path_lengths, unfold
from unfolding.lengths import exact_lengths


def main() raises:
    var checked = 0
    for second in range(2):  # the histories 0^w and 01^w
        var g = Graph(1)
        var r = 0
        for _ in range(5):
            var plain = path_lengths(g, r)
            var fast = exact_lengths(g, r)
            for v in range(g.size()):
                for d in range(g.size()):
                    assert_equal(fast.has(v, d), plain[v][d])
            checked += 1
            var u = unfold(g, r)
            for i in range(u.graph.size()):
                if u.vertex[i] == r and u.depth[i] == second:
                    r = i
                    break
            g = u.graph.copy()
    print("exact solver agrees on", checked, "graphs")
