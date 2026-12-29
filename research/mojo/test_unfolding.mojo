"""Checks against the known sizes, and the smallest non-twin symmetry.

Run from research/: mojo run -I mojo mojo/test_unfolding.mojo
"""

from std.testing import assert_equal

from unfolding.graph import Graph, Unfolding, unfold
from unfolding.repeats import Adj, Runs, EdgeBirth, Both, advance, unfold_under, edges as adj_edges
from unfolding.symmetry import (
    isomorphic,
    lift_generators,
    symmetry,
    vertex_orbits,
)


def edges(g: Graph) -> Int:
    var total = 0
    for v in range(g.size()):
        total += len(g.adj[v])
    return total // 2


def orbits(g: Graph, colours: List[Int]) raises -> Int:
    """The number of orbits of the colour-preserving automorphisms."""
    var parent = List[Int]()
    for i in range(g.size()):
        parent.append(i)

    def root(mut parent: List[Int], var x: Int) -> Int:
        while parent[x] != x:
            x = parent[x]
        return x

    for p in lift_generators(symmetry(g, colours)):
        for i in range(g.size()):
            var a = root(parent, i)
            var b = root(parent, p[i])
            parent[a] = b
    var count = 0
    for i in range(g.size()):
        count += 1 if parent[i] == i else 0
    return count


def history(second: Int, nodes: List[Int], links: List[Int], name: String) raises:
    """Roots 0, then the node (old root, `second`) at every later step.

    second = 0 is the history 0^w, second = 1 is 01^w.
    """
    var g = Graph(1)
    var r = 0
    for k in range(1, len(nodes)):
        var u = unfold(g, r)
        assert_equal(u.graph.size(), nodes[k])
        assert_equal(edges(u.graph), links[k])
        print(
            name,
            "G" + String(k + 1),
            ": nodes",
            u.graph.size(),
            "| orbits",
            orbits(u.graph, u.depth.copy()),
            "| log2 |Aut|",
            symmetry(u.graph, u.depth.copy()).order().log2_floor(),
        )
        # The next root is the node (r, second).
        for i in range(u.graph.size()):
            if u.vertex[i] == r and u.depth[i] == second:
                r = i
                break
        g = u.graph.copy()


def distinct_graphs(steps: Int) raises:
    """Every history: how many different graphs are G2, G3, ... G_steps."""
    var expected: List[Int] = [1, 1, 4, 39, 1412]
    var level = List[Graph]()
    level.append(Graph(1))
    for k in range(steps - 1):
        var next_level = List[Graph]()
        # Only graphs with the same sizes and degrees can be isomorphic.
        var buckets = Dict[String, List[Int]]()
        for g in level:
            for r in vertex_orbits(g):
                var h = unfold(g, r).graph.copy()
                var degrees = List[Int]()
                for v in range(h.size()):
                    degrees.append(len(h.adj[v]))
                sort(degrees)
                var key = String(h.size())
                for d in degrees:
                    key += "," + String(d)
                if key not in buckets:
                    buckets[key] = List[Int]()
                var new = True
                for i in buckets[key]:
                    if isomorphic(next_level[i], h):
                        new = False
                        break
                if new:
                    buckets[key].append(len(next_level))
                    next_level.append(h^)
        assert_equal(len(next_level), expected[k])
        print("distinct G" + String(k + 2) + ":", len(next_level))
        level = next_level^


def birth_rule() raises:
    """The `EdgeBirth` rule along the always-origin history, and `Runs(1)` against
    the path search."""
    var nodes: List[Int] = [1, 3, 12, 73]
    var links: List[Int] = [0, 2, 13, 102]
    var g: Adj = [List[Int]()]
    var rule = EdgeBirth()
    for k in range(4):
        assert_equal(len(g), nodes[k], "birth rule nodes")
        assert_equal(adj_edges(g), links[k], "birth rule edges")
        if k < 3:
            _ = advance(g, rule, 0)
    var seed: Adj = [List[Int]()]
    var path = Graph(1)
    for _ in range(4):
        var next = unfold_under(seed, 0, Runs(1))
        var other = unfold(path, 0)
        assert_equal(len(next.graph), other.graph.size(), "Runs(1) nodes")
        seed = next.graph.copy()
        path = other.graph.copy()


def both_rules() raises:
    """Ending on a repeated vertex or birth node, along the always-origin history."""
    var g: Adj = [List[Int]()]
    var rule = Both(Runs(1), EdgeBirth())
    var nodes = 1
    for k in range(2, 10):
        var step = advance(g, rule, 0)
        nodes = 2 if k == 2 else 2 * nodes + 1
        assert_equal(len(g), nodes, "both rules nodes")
        assert_equal(adj_edges(g), (1 << k) - k - 1, "both rules edges")
        assert_equal(step.longest, k - 2, "both rules longest path")


def main() raises:
    both_rules()
    birth_rule()
    history(0, [1, 2, 5, 12, 59, 1189], [0, 1, 4, 13, 79, 2115], "0^w ")
    history(1, [1, 2, 5, 13, 42, 365], [0, 1, 4, 13, 51, 586], "01^w")
    distinct_graphs(5)

    var square = Graph(4)
    square.add_edge(0, 1)
    square.add_edge(1, 2)
    square.add_edge(2, 3)
    square.add_edge(3, 0)
    var u = unfold(square, 0)
    assert_equal(u.graph.size(), 15)
    var s = symmetry(u.graph, u.depth.copy())
    assert_equal(s.order().log2_floor(), 3)  # |Aut| = 8
    assert_equal(s.twins.log2_floor(), 1)  # twin swaps alone give 2
    print("all checks passed")
