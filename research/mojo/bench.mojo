"""Times the slow parts of the library on fixed work.

    mojo run -I mojo mojo/bench.mojo      (from research/)

One line per workload: name, milliseconds (best of 3) and a result that must
not change, separated by tabs. `tasks.mojo bench-compare` runs it against an earlier
commit on the same machine.
"""

from std.time import perf_counter_ns

from unfolding.graph import Graph, unfold
from unfolding.lengths import exact_lengths
from unfolding.limit import next_ball, one_vertex
from unfolding.store import search
from unfolding.symmetry import isomorphic, symmetry, vertex_orbits
from unfolding.witness import Search


@fieldwise_init
struct Rooted(Movable):
    var graph: Graph
    var root: Int


def stationary(steps: Int) -> Rooted:
    """(G_steps, r) of 0^w."""
    var g = Graph(1)
    var r = 0
    for _ in range(steps - 1):
        var u = unfold(g, r)
        for i in range(u.graph.size()):
            if u.vertex[i] == r and u.depth[i] == 0:
                r = i
                break
        g = u.graph.copy()
    return Rooted(g^, r)


def unfoldings() raises -> Int:
    """Path search and unfolding, G1 to G6."""
    var total = 0
    for _ in range(100):
        total += stationary(6).graph.size()
    return total


def symmetry_g6() raises -> Int:
    var h = stationary(6)
    var rooted = List[Int](length=h.graph.size(), fill=0)
    var total = symmetry(h.graph, rooted).order().log2_floor()
    rooted[h.root] = 1
    for _ in range(4):
        total += symmetry(h.graph, rooted).order().log2_floor()
    return total


def orbits_g6() raises -> Int:
    return len(vertex_orbits(stationary(6).graph))


def all_histories() raises -> Int:
    """Every history to G5, one root per orbit, then the symmetry of each result."""
    var level = List[Graph]()
    level.append(Graph(1))
    var total = 0
    for k in range(5):
        var next = List[Graph]()
        for g in level:
            for r in vertex_orbits(g):
                var u = unfold(g, r)
                total += symmetry(u.graph, u.depth.copy()).order().log2_floor()
                if k < 4:
                    next.append(u.graph.copy())
        level = next^
    return total


def isomorphism() raises -> Int:
    """G5 of 0^w against its relabellings, and against G5 of a smaller history."""
    var g = stationary(5).graph.copy()
    var n = g.size()
    var total = 0
    for shift in range(1, n):
        var h = Graph(n)
        for v in range(n):
            for w in g.adj[v]:
                if v < w:
                    h.add_edge((v * 7 + shift) % n, (w * 7 + shift) % n)
        total += Int(isomorphic(g, h))
    return total


def exact_g5() raises -> Int:
    var h = stationary(5)
    var total = 0
    for _ in range(20):
        var lengths = exact_lengths(h.graph, h.root)
        for v in range(h.graph.size()):
            total += lengths.count(v)
    return total


def plain_search_g6() raises -> Int:
    """Exhaustive search on G6, stopped after 20 million path extensions."""
    var h = stationary(6)
    var lengths = search(h.graph, h.root, 20_000_000)
    var total = 0
    for found in lengths.found:
        total += Int(found)
    return total


def witness_g6() raises -> Int:
    var h = stationary(6)
    var s = Search(h.graph.copy(), h.root, 1)
    s.run(3_000_000, 64, 256)
    var total = 0
    for v in range(h.graph.size()):
        total += s.found.count(v)
    return total


def limit_ball() raises -> Int:
    var ball = one_vertex()
    for radius in range(1, 12):
        ball = next_ball(ball, radius)
    return ball.size()


def report(name: String, work: def() raises thin -> Int) raises:
    var best = Int.max
    var result = 0
    for i in range(3):
        var start = perf_counter_ns()
        var got = work()
        best = min(best, Int(perf_counter_ns() - start))
        if i > 0 and got != result:
            raise Error(name + " is not deterministic")
        result = got
    print(name, best // 1_000_000, result, sep="\t")


def main() raises:
    report("unfold-G6-x100", unfoldings)
    report("symmetry-G6", symmetry_g6)
    report("orbits-G6", orbits_g6)
    report("symmetry-all-G5", all_histories)
    report("isomorphism-G5", isomorphism)
    report("exact-lengths-G5", exact_g5)
    report("plain-search-G6", plain_search_g6)
    report("witness-G6", witness_g6)
    report("limit-ball", limit_ball)
