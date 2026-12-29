"""Unfolding from a seed graph instead of one vertex (docs/rule/lattice.md): sizes,
and that every edge and distance is that of the lattice over the seed.

Run from research/: mojo run -I mojo experiments/seeds.mojo
"""

from std.testing import assert_equal, assert_true

from unfolding.lattice import is_step_over, distance
from unfolding.repeats import Adj, Runs, BUDGET, advance, distances


def graph(n: Int, edges: List[Tuple[Int, Int]]) -> Adj:
    var g = Adj()
    for _ in range(n):
        g.append(List[Int]())
    for e in edges:
        g[e[0]].append(e[1])
        g[e[1]].append(e[0])
    return g^


def history(name: String, seed: Adj, graphs: Int) raises:
    """The always-origin history from vertex 0 of `seed`."""
    var g = seed.copy()
    var rule = Runs(1)
    var vertex = List[Int]()  # each node's seed vertex
    var words = List[List[Int]]()
    for v in range(len(g)):
        vertex.append(v)
        words.append(List[Int]())
    var sizes = String(len(g))
    for k in range(2, graphs + 1):
        var step = advance(g, rule, 0)
        if step.steps >= BUDGET:
            sizes += String(", >= ", len(g))
            break
        sizes += String(", ", len(g))
        var next_vertex = List[Int]()
        var next_words = List[List[Int]]()
        for i in range(len(step.vertex)):
            next_vertex.append(vertex[step.vertex[i]])
            var word = words[step.vertex[i]].copy()
            word.append(step.depth[i])
            next_words.append(word^)
        vertex = next_vertex^
        words = next_words^
        for a in range(len(g)):
            for b in g[a]:
                assert_true(is_step_over(seed, vertex[a], words[a], vertex[b], words[b]))
        # the merged graph is a cut, so its distances are at least the lattice's
        var found = distances(g, 0)
        for a in range(len(g)):
            var lattice = distance(words[0], words[a], distances(seed, vertex[0])[vertex[a]])
            assert_equal(found[a], lattice, "distance from the origin")
    print(name, ":", sizes)


def main() raises:
    history("vertex", graph(1, []), 6)
    history("edge", graph(2, [(0, 1)]), 5)
    history("path of 3, from an end", graph(3, [(0, 1), (1, 2)]), 4)
    history("path of 3, from the middle", graph(3, [(0, 1), (0, 2)]), 4)
    history("triangle", graph(3, [(0, 1), (1, 2), (2, 0)]), 4)
    history("square", graph(4, [(0, 1), (1, 2), (2, 3), (3, 0)]), 4)
    history("complete on 4", graph(4, [(0, 1), (0, 2), (0, 3), (1, 2), (1, 3), (2, 3)]), 3)
