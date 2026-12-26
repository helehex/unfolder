"""The symmetry search against brute force over all permutations.

Run from research/: mojo run -I mojo mojo/test_symmetry.mojo
"""

from std.testing import assert_equal, assert_true

from unfolding.graph import Graph
from unfolding.symmetry import Order, isomorphic, lift_generators, symmetry, vertex_orbits


def permutations(n: Int) -> List[List[Int]]:
    var out = List[List[Int]]()
    out.append(List[Int]())
    for i in range(n):
        var next = List[List[Int]]()
        for p in out:
            for at in range(i + 1):
                var q = p.copy()
                q.insert(at, i)
                next.append(q^)
        out = next^
    return out^


def keeps(g: Graph, colours: List[Int], p: List[Int]) -> Bool:
    """True when p is a colour-preserving automorphism."""
    for v in range(g.size()):
        if colours[p[v]] != colours[v]:
            return False
        for w in g.adj[v]:
            if not g.has_edge(p[v], p[w]):
                return False
    return True


def check(g: Graph, colours: List[Int], all: List[List[Int]]) raises:
    var autos = 0
    for p in all:
        autos += 1 if keeps(g, colours, p) else 0
    var s = symmetry(g, colours)
    var expected = Order()
    expected.times(autos)
    assert_true(s.order().equals(expected), "wrong group order")
    for p in lift_generators(s):
        assert_true(keeps(g, colours, p), "a generator is not an automorphism")


def graph_of(n: Int, mask: Int) -> Graph:
    var g = Graph(n)
    var bit = 0
    for i in range(n):
        for j in range(i + 1, n):
            if (mask >> bit) & 1:
                g.add_edge(i, j)
            bit += 1
    return g^


def main() raises:
    var checked = 0
    for n in range(1, 7):
        var all = permutations(n)
        var plain = List[Int](length=n, fill=0)
        var rooted = plain.copy()
        rooted[0] = 1
        for mask in range(1 << (n * (n - 1) // 2)):
            var g = graph_of(n, mask)
            check(g, plain, all)
            check(g, rooted, all)
            checked += 2
            # vertex_orbits against the brute-force orbits.
            var reps = List[Int]()
            for v in range(n):
                var first = v
                for p in all:
                    if p[v] < first and keeps(g, plain, p):
                        first = p[v]
                if first == v:
                    reps.append(v)
            var got = vertex_orbits(g)
            assert_equal(len(got), len(reps))
            for i in range(len(reps)):
                assert_equal(got[i], reps[i])
    print("group orders and orbits agree on", checked, "coloured graphs, n <= 6")

    # isomorphic, on connected graphs with 5 vertices, against brute force.
    var all = permutations(5)
    var connected = List[Int]()
    for mask in range(1 << 10):
        var g = graph_of(5, mask)
        var seen: List[Int] = [0]
        var i = 0
        while i < len(seen):
            for w in g.adj[seen[i]]:
                if w not in seen:
                    seen.append(w)
            i += 1
        if len(seen) == 5:
            connected.append(mask)
    var pairs = 0
    for k in range(0, len(connected), 7):
        for m in range(0, len(connected), 11):
            var g = graph_of(5, connected[k])
            var h = graph_of(5, connected[m])
            var same = False
            for p in all:
                var ok = True
                for v in range(5):
                    if len(g.adj[v]) != len(h.adj[p[v]]):
                        ok = False
                        break
                    for w in g.adj[v]:
                        if not h.has_edge(p[v], p[w]):
                            ok = False
                if ok:
                    same = True
                    break
            assert_equal(isomorphic(g, h), same)
            pairs += 1
    print("isomorphic agrees on", pairs, "pairs")
