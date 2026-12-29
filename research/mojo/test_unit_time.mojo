"""Unfolding in unit time (docs/unit-time.md), against a plain second version that
lists every walk until its first repeat."""

from unfolding.graph import Graph
from unfolding.unit_time import UnitUnfolding, unfold_unit


def check(name: String, ok: Bool) raises:
    if not ok:
        raise Error("FAIL " + name)


def _gcd(a: Int, b: Int) -> Int:
    return a if b == 0 else _gcd(b, a % b)


def _place(v: Int, i: Int, length: Int) -> String:
    var c = _gcd(i, length)
    return String(v, "@", i // c, "/", length // c)


def plain(g: Graph, r: Int, mut nodes: Dict[String, Bool], mut edges: Dict[String, Bool]) raises:
    """Breadth first over walks: each grows by a stay or a step until it repeats."""
    var walks: List[List[Int]] = [[r]]
    while len(walks):
        var walk = walks.pop()
        var steps: List[Int] = [walk[len(walk) - 1]]
        for w in g.adj[walk[len(walk) - 1]]:
            steps.append(w)
        for w in steps:
            var longer = walk.copy()
            var repeats = w in walk
            longer.append(w)
            if not repeats:
                walks.append(longer^)
                continue
            var length = len(longer) - 1
            for i in range(length + 1):
                nodes[_place(longer[i], i, length)] = True
                if i < length:
                    edges[_place(longer[i], i, length) + " " + _place(longer[i + 1], i + 1, length)] = True


def same(g: Graph, u: UnitUnfolding) raises:
    var nodes = Dict[String, Bool]()
    var edges = Dict[String, Bool]()
    plain(g, 0, nodes, edges)
    check("node count", len(nodes) == u.graph.size())
    var found = 0
    for a in range(u.graph.size()):
        var x = _place(u.vertex[a], u.num[a], u.den[a])
        check("node " + x, x in nodes)
        for b in u.graph.adj[a]:
            if x + " " + _place(u.vertex[b], u.num[b], u.den[b]) in edges:
                found += 1
    check("edges", found == len(edges))
    var total = 0
    for a in range(u.graph.size()):
        total += len(u.graph.adj[a])
    check("no extra edges", total == 2 * len(edges))


def main() raises:
    # The history 0^w: node 0 is always the root.
    var g = Graph(1)
    var sizes: List[Int] = [2, 4, 14, 639]
    var longest: List[Int] = [1, 2, 4, 14]
    for k in range(4):
        var u = unfold_unit(g, 0)
        check("size of G" + String(k + 2), u.graph.size() == sizes[k])
        same(g, u)
        # The times are the Farey sequence of the longest lasso's length.
        var m = longest[k]
        var farey = 1
        for q in range(1, m + 1):
            for p in range(1, q + 1):
                if _gcd(p, q) == 1:
                    farey += 1
        var times = 1
        var ends = 0
        for a in range(1, u.graph.size()):
            if u.time(a) != u.time(a - 1):
                times += 1
            if u.num[a] == u.den[a]:
                ends += 1
        check("Farey times", times == farey)
        check("time 1 is a copy of the vertices", ends == g.size())
        g = u.graph.copy()
    print("unit time: ok")
