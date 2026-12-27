"""Every (graph, root) pair with graph G1..G5 of any history, up to isomorphism:
all paths are enumerated, and no vertex has a gap in its path lengths.

Run from research/: mojo run -I mojo mojo/check_gapfree.mojo
"""

from std.testing import assert_equal

from unfolding.graph import Graph, path_lengths
from unfolding.histories import next_level
from unfolding.symmetry import vertex_orbits


def main() raises:
    var level = List[Graph]()
    level.append(Graph(1))
    var pairs = 0
    var with_gaps = 0
    var largest = 0
    for k in range(5):
        if k:
            level = next_level(level)
        for g in level:
            var n = g.size()
            largest = max(largest, n)
            for r in vertex_orbits(g):
                var lengths = path_lengths(g, r)
                var gap = False
                for v in range(n):
                    var low = -1
                    var high = -1
                    var count = 0
                    for d in range(n):
                        if lengths[v][d]:
                            if low < 0:
                                low = d
                            high = d
                            count += 1
                    if low >= 0 and count != (high - low) // 2 + 1:
                        gap = True
                pairs += 1
                with_gaps += 1 if gap else 0
        print("G" + String(k + 1) + ":", len(level), "graphs")
    print("pairs checked", pairs, "with gaps", with_gaps, "max nodes", largest)
    assert_equal(pairs, 1457)
    assert_equal(with_gaps, 0)
    assert_equal(largest, 60)
