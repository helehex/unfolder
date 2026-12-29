"""The observer that moves by its own walk, for docs/walks/walks.md.

Run from research/: mojo run -I mojo mojo/observer.mojo

The next root r_(k+1) is the node of G_(k+1) where a uniform random lasso of G_k
from r_k ends. Histories are followed exactly, each with its probability, up to
(G5, r5) and so to every G6. The walk on G6 itself is sampled.
"""

from std.math import log2, sqrt
from std.random import seed, random_float64, random_si64

from unfolding.graph import Graph, unfold
from walks import law_of


struct Sums(Movable):
    var tau: List[Float64]
    var stay: List[Float64]
    """P(the walk on G_k ends by staying), so that r_(k+1) is a leaf."""
    var size6: List[Int]
    var weight6: List[Float64]

    def __init__(out self):
        self.tau = List[Float64](length=7, fill=0.0)
        self.stay = List[Float64](length=7, fill=0.0)
        self.size6 = List[Int]()
        self.weight6 = List[Float64]()


def follow(g: Graph, r: Int, k: Int, w: Float64, mut sums: Sums):
    var law = law_of(g, r, 1e-11)
    sums.tau[k] += w * law.tau
    sums.stay[k] += w * law.stay
    var u = unfold(g, r)
    if k == 5:
        sums.size6.append(u.graph.size())
        sums.weight6.append(w)
        return
    for x in range(u.graph.size()):
        var i = u.depth[x] * law.n + u.vertex[x]
        var stop = law.p[i] - law.q[i]
        if stop > 1e-12:
            follow(u.graph, x, k + 1, w * stop, sums)


def one_walk(g: Graph, r: Int, mut length: Int, mut stayed: Bool) -> Int:
    """A uniform lasso from r: returns its end vertex."""
    var used = List[Bool](length=g.size(), fill=False)
    var v = r
    length = 0
    while not used[v]:
        used[v] = True
        var k = Int(random_si64(0, Int64(len(g.adj[v]))))
        stayed = k == len(g.adj[v])
        if not stayed:
            v = g.adj[v][k]
        length += 1
    return v


def sample(samples: Int):
    """Random histories to (G6, r6), then one walk on G6."""
    var sum = 0.0
    var squares = 0.0
    var leaf = 0
    for _ in range(samples):
        var g = Graph(1)
        var r = 0
        var length = 0
        var stayed = False
        for _ in range(5):
            var v = one_walk(g, r, length, stayed)
            var u = unfold(g, r)
            for x in range(u.graph.size()):
                if u.vertex[x] == v and u.depth[x] == length:
                    r = x
                    break
            g = u.graph.copy()
        _ = one_walk(g, r, length, stayed)
        sum += Float64(length)
        squares += Float64(length * length)
        if stayed:
            leaf += 1
    var mean = sum / Float64(samples)
    var se = sqrt((squares / Float64(samples) - mean * mean) / Float64(samples))
    print(
        "walk on G6 (", samples, "sampled histories ): E[tau]", mean, "+-", se,
        " P(stays)", Float64(leaf) / Float64(samples),
    )


def main() raises:
    seed(1)
    var sums = Sums()
    follow(Graph(1), 0, 1, 1.0, sums)
    for k in range(1, 6):
        print(
            "G" + String(k), " E[tau]", sums.tau[k], " P(next root a leaf by a stay)", sums.stay[k],
            " drift E[tau] - 2 P(stay)", sums.tau[k] - 2 * sums.stay[k],
        )
    var total = 0.0
    var mean = 0.0
    var least = sums.size6[0]
    var most = 0
    for i in range(len(sums.size6)):
        total += sums.weight6[i]
        mean += sums.weight6[i] * log2(Float64(sums.size6[i] + 1)) / 64
        least = min(least, sums.size6[i])
        most = max(most, sums.size6[i])
    print("histories to G6:", len(sums.size6), " total probability", total)
    print("|G6| from", least, "to", most, " E[log2(|G6|+1)/64]", mean)
    for bound in [100, 200, 400, 600, 800, 1000]:
        var below = 0.0
        for i in range(len(sums.size6)):
            if sums.size6[i] <= bound:
                below += sums.weight6[i]
        print("  P(|G6| <=", bound, ") =", below)
    sample(20000)
