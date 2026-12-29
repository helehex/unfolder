"""Checks for docs/hardness/shortcut.md (task A: is there a shortcut?).

1. The reduction of Theorem 1, on every graph with at most 6 vertices:
   (t', n+1) is a node of U(G + pendant t', r) exactly when G has a Hamiltonian
   path from r to t. Also the general form: (t, n) is a node of U(G, r) exactly
   when G has a Hamiltonian path from r that ends in N[t].
2. How many self-avoiding paths the naive method has to look at, G2 .. G6 of 0^w
   (exact up to G5, Knuth's estimator for G6).
3. A greedy upper bound for the treewidth of G2 .. G6, the width that a dynamic
   programme over a tree decomposition would have to pay for.

Run from research/: mojo run -I mojo mojo/check_shortcut.mojo
"""

from std.math import log10
from std.testing import assert_equal

from unfolding.graph import Graph, Unfolding, unfold


# 1. Hamiltonian paths and nodes of the unfolding.


def _extend(g: Graph, v: Int, count: Int, mut used: List[Bool], target: List[Bool]) -> Bool:
    """Is there a path that goes on from v, visits every vertex, and ends in `target`?"""
    if count == g.size():
        return target[v]
    for w in g.adj[v]:
        if not used[w]:
            used[w] = True
            if _extend(g, w, count + 1, used, target):
                used[w] = False
                return True
            used[w] = False
    return False


def hamiltonian_path(g: Graph, r: Int, target: List[Bool]) -> Bool:
    """A Hamiltonian path from r that ends in the set `target`."""
    var used = List[Bool](length=g.size(), fill=False)
    used[r] = True
    return _extend(g, r, 1, used, target)


def has_node(u: Unfolding, v: Int, d: Int) -> Bool:
    for i in range(len(u.vertex)):
        if u.vertex[i] == v and u.depth[i] == d:
            return True
    return False


def graph_from_mask(n: Int, mask: Int) -> Graph:
    var g = Graph(n)
    var bit = 0
    for a in range(n):
        for b in range(a + 1, n):
            if (mask >> bit) & 1 == 1:
                g.add_edge(a, b)
            bit += 1
    return g^


def check_reduction() raises:
    for n in range(2, 7):
        var pairs = n * (n - 1) // 2
        var yes = 0
        var general = 0
        for mask in range(1 << pairs):
            var g = graph_from_mask(n, mask)
            var t = n - 1

            # Theorem 1: the pendant vertex n at t.
            var h = graph_from_mask(n, mask)
            var h2 = Graph(n + 1)
            for a in range(n):
                for b in h.adj[a]:
                    if a < b:
                        h2.add_edge(a, b)
            h2.add_edge(t, n)
            var ends_at_t = List[Bool](length=n, fill=False)
            ends_at_t[t] = True
            var expected = hamiltonian_path(g, 0, ends_at_t)
            assert_equal(has_node(unfold(h2, 0), n, n + 1), expected)
            if expected:
                yes += 1

            # The general form, for every t: a node at depth n over t.
            var u = unfold(g, 0)
            for s in range(n):
                var near = List[Bool](length=n, fill=False)
                near[s] = True
                for w in g.adj[s]:
                    near[w] = True
                assert_equal(has_node(u, s, n), hamiltonian_path(g, 0, near))
                general += 1
        print("n =", n, ":", 1 << pairs, "graphs,", yes, "with a Hamiltonian path 0 -> n-1;", general, "node tests agree")


# 2. The size of the naive search.


def count_paths(g: Graph, v: Int, mut used: List[Bool]) -> Int:
    """The number of self-avoiding paths that start with the path ending at v."""
    var total = 1
    for w in g.adj[v]:
        if not used[w]:
            used[w] = True
            total += count_paths(g, w, used)
            used[w] = False
    return total


struct Rng(Movable):
    var state: UInt64

    def __init__(out self, seed: UInt64):
        self.state = seed

    def below(mut self, n: Int) -> Int:
        self.state = self.state * 6364136223846793005 + 1442695040888963407
        return Int((self.state >> 33) % UInt64(n))


def knuth_estimate(g: Graph, r: Int, samples: Int, mut rng: Rng) -> Float64:
    """Unbiased estimate of the number of self-avoiding paths from r (Knuth 1975)."""
    var sum = 0.0
    for _ in range(samples):
        var used = List[Bool](length=g.size(), fill=False)
        used[r] = True
        var v = r
        var weight = 1.0
        var total = 1.0
        while True:
            var free = List[Int]()
            for w in g.adj[v]:
                if not used[w]:
                    free.append(w)
            if len(free) == 0:
                break
            weight *= Float64(len(free))
            total += weight
            v = free[rng.below(len(free))]
            used[v] = True
        sum += total
    return sum / Float64(samples)


def history_graphs(count: Int) -> List[Unfolding]:
    """G2 .. G_{count+1} of the history 0^w; the root is always the origin."""
    var out = List[Unfolding]()
    var g = Graph(1)
    for _ in range(count):
        var u = unfold(g, 0)
        g = u.graph.copy()
        out.append(u^)
    return out^


# 3. A greedy treewidth upper bound.


def greedy_width(g: Graph) -> Int:
    """Eliminate a vertex of least degree each time. The largest degree seen is
    the width of a tree decomposition, so an upper bound for the treewidth."""
    var n = g.size()
    var adj = List[List[Bool]]()
    var degree = List[Int](length=n, fill=0)
    for v in range(n):
        adj.append(List[Bool](length=n, fill=False))
        for w in g.adj[v]:
            adj[v][w] = True
            degree[v] += 1
    var gone = List[Bool](length=n, fill=False)
    var width = 0
    for _ in range(n):
        var best = -1
        for v in range(n):
            if not gone[v] and (best < 0 or degree[v] < degree[best]):
                best = v
        width = max(width, degree[best])
        gone[best] = True
        var nbrs = List[Int]()
        for w in range(n):
            if adj[best][w] and not gone[w]:
                nbrs.append(w)
        for a in nbrs:
            adj[a][best] = False
            degree[a] -= 1
        for a in nbrs:
            for b in nbrs:
                if a < b and not adj[a][b]:
                    adj[a][b] = True
                    adj[b][a] = True
                    degree[a] += 1
                    degree[b] += 1
    return width


def main() raises:
    print("1. Hamiltonian paths and nodes of U")
    check_reduction()

    print("2. self-avoiding paths from the origin, 0^w")
    var graphs = history_graphs(5)
    var rng = Rng(12345)
    for i in range(len(graphs)):
        ref u = graphs[i]
        var name = "G" + String(i + 2)
        if i + 2 <= 5:
            var used = List[Bool](length=u.graph.size(), fill=False)
            used[0] = True
            print(name, ":", u.graph.size(), "nodes,", count_paths(u.graph, 0, used), "paths (exact)")
        else:
            var est = knuth_estimate(u.graph, 0, 20000, rng)
            print(name, ":", u.graph.size(), "nodes, about 10^" + String(Int(log10(est))), "paths (Knuth, 20000 samples)")

    print("3. greedy treewidth upper bound, 0^w")
    for i in range(len(graphs)):
        print("G" + String(i + 2), ":", graphs[i].graph.size(), "nodes, width <=", greedy_width(graphs[i].graph))
