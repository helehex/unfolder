"""The fast exact solver agrees with plain enumeration on every (graph, root)
pair of G1..G5 of every history, and on random graphs rich in cut vertices and
twins, where its two reductions bite.

Run from research/: mojo run -I mojo mojo/check_lengths.mojo
"""

from std.testing import assert_equal

from unfolding.graph import Graph, path_lengths
from unfolding.histories import next_level
from unfolding.lengths import exact_lengths
from unfolding.symmetry import vertex_orbits
from unfolding.witness import Rng


def compare(g: Graph, r: Int) raises:
    var plain = path_lengths(g, r)
    var fast = exact_lengths(g, r)
    for v in range(g.size()):
        for d in range(g.size()):
            assert_equal(fast.has(v, d), plain[v][d])


def random_graph(mut rng: Rng) -> Graph:
    """A connected graph grown by pendants, twins and chords."""
    var n = 2 + rng.below(13)
    var g = Graph(n)
    for v in range(1, n):
        var u = rng.below(v)
        var near: List[Int] = [u]
        if rng.below(10) < 3 and g.adj[u]:
            near = g.adj[u].copy()
        if rng.below(10) < 3:
            near.append(rng.below(v))
        for w in near:
            if not g.has_edge(v, w):
                g.add_edge(v, w)
    return g^


def main() raises:
    var pairs = 0
    var level = List[Graph]()
    level.append(Graph(1))
    for k in range(5):
        if k:
            level = next_level(level)
        for g in level:
            for r in vertex_orbits(g):
                compare(g, r)
                pairs += 1
    var rng = Rng(1)
    for _ in range(5000):
        var g = random_graph(rng)
        compare(g, rng.below(g.size()))
        pairs += 1
    print("exact solver matches plain enumeration on", pairs, "(graph, root) pairs")
