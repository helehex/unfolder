"""Cheap measures of complexity, on the current rule and two controls
(../docs/hardness/complexity.md).

  ours      U(G, r) along 0^w and 01^w
  tree      arrows kept: every node gains a leaf (binomial trees, Theorem A)
  random    a random connected graph with the nodes and edges of G6 of 0^w

For each G_k:
  orbits    vertex orbits of the automorphism group (distinct positions)
  R1, R2    colour-refinement classes after 1 and 2 rounds (kinds of neighbourhood),
            with the entropy, in bits, of the class of a random node
  stable    classes once refinement stops
and for a walk on G_k that picks uniformly in N[v] until its first repeat:
  H(node)   entropy of the node of G_(k+1) where it ends, against log2 |G_(k+1)|
  length    its mean number of steps

Exact up to the walk on G5; on G6 the walk is sampled.

Run from research/: mojo run -I mojo experiments/complexity.mojo
"""

from std.math import log2
from std.random import seed, random_ui64

from unfolding.graph import Graph, unfold
from unfolding.symmetry import vertex_orbits


@fieldwise_init
struct Stage(Copyable, Movable):
    var graph: Graph
    var root: Int


def ours(steps: Int, leaf_first: Bool) -> List[Stage]:
    """G1 .. G_steps with their roots: the origin (0^w), or the stay leaf of the
    last root, taken once from G2 on (01^w)."""
    var out: List[Stage] = [Stage(Graph(1), 0)]
    for _ in range(steps - 1):
        var last = out[len(out) - 1].copy()
        var u = unfold(last.graph, last.root)
        var root = 0
        if leaf_first:
            for i in range(len(u.depth)):
                if u.vertex[i] == last.root and u.depth[i] == 1:
                    root = i
        out.append(Stage(u.graph.copy(), root))
    return out^


def kept_tree(k: Int) -> Graph:
    """The binomial tree with 2^(k-1) nodes, edges pointing away from node 0."""
    var g = Graph(1)
    for _ in range(k - 1):
        var n = g.size()
        for v in range(n):
            g.adj.append(List[Int]())
            g.adj[v].append(g.size() - 1)
    return g^


def undirected(g: Graph) -> Graph:
    var h = Graph(g.size())
    for v in range(g.size()):
        for w in g.adj[v]:
            h.add_edge(v, w)
    return h^


def random_graph(n: Int, edges: Int) -> Graph:
    """A random recursive tree, then random extra edges."""
    var g = Graph(n)
    for v in range(1, n):
        g.add_edge(v, Int(random_ui64(0, UInt64(v - 1))))
    var left = edges - (n - 1)
    while left > 0:
        var a = Int(random_ui64(0, UInt64(n - 1)))
        var b = Int(random_ui64(0, UInt64(n - 1)))
        if a != b and not g.has_edge(a, b):
            g.add_edge(a, b)
            left -= 1
    return g^


def entropy(counts: List[Float64]) -> Float64:
    var total = 0.0
    for c in counts:
        total += c
    var h = 0.0
    for c in counts:
        if c > 0:
            h -= c / total * log2(c / total)
    return h


@fieldwise_init
struct Classes(Copyable, Movable):
    var count: Int
    var bits: Float64


def refine(g: Graph, mut colour: List[Int]) raises -> Classes:
    """One round of colour refinement."""
    var ids = Dict[String, Int]()
    var next = List[Int](length=g.size(), fill=0)
    var counts = List[Float64]()
    for v in range(g.size()):
        var near = List[Int]()
        for w in g.adj[v]:
            near.append(colour[w])
        sort(near)
        var key = String(colour[v]) + ":"
        for c in near:
            key += String(c) + ","
        if key not in ids:
            ids[key] = len(counts)
            counts.append(0.0)
        next[v] = ids[key]
        counts[next[v]] += 1.0
    colour = next^
    return Classes(len(counts), entropy(counts))


def two(x: Float64) -> String:
    var t = Int(x * 100 + 0.5)
    return String(t // 100) + "." + String((t % 100) // 10) + String(t % 10)


def shape(name: String, g: Graph) raises:
    var seen = Dict[Int, Bool]()
    for r in vertex_orbits(g):
        seen[r] = True
    var colour = List[Int](length=g.size(), fill=0)
    var r1 = refine(g, colour)
    var r2 = refine(g, colour)
    var last = r2.copy()
    while True:
        var now = refine(g, colour)
        if now.count == last.count:
            break
        last = now.copy()
    print(
        name, " n", g.size(), " orbits", len(seen),
        " R1", r1.count, two(r1.bits), " R2", r2.count, two(r2.bits),
        " stable", last.count, two(last.bits),
    )


struct Ends(Movable):
    """The law of the walk: weight on each node (v, d) of the next graph."""

    var weight: Dict[Int, Float64]
    var length: Float64

    def __init__(out self):
        self.weight = Dict[Int, Float64]()
        self.length = 0.0

    def add(mut self, v: Int, d: Int, p: Float64) raises:
        var key = v * 1000003 + d
        if key in self.weight:
            self.weight[key] += p
        else:
            self.weight[key] = p
        self.length += p * Float64(d)

    def bits(self) raises -> Float64:
        var all = List[Float64]()
        for e in self.weight.items():
            all.append(e.value)
        return entropy(all)


def exact(g: Graph, v: Int, d: Int, p: Float64, mut used: List[Bool], mut out: Ends) raises:
    """Every path and lasso from here, with its probability p/|N[v]|."""
    var q = p / Float64(len(g.adj[v]) + 1)
    out.add(v, d + 1, q)  # stay
    for w in g.adj[v]:
        if used[w]:
            out.add(w, d + 1, q)
        else:
            used[w] = True
            exact(g, w, d + 1, q, used, out)
            used[w] = False


def sampled(g: Graph, r: Int, samples: Int) raises -> Ends:
    var out = Ends()
    var mark = List[Int](length=g.size(), fill=-1)
    var p = 1.0 / Float64(samples)
    for s in range(samples):
        var v = r
        var d = 0
        mark[v] = s
        while True:
            var i = Int(random_ui64(0, UInt64(len(g.adj[v]))))
            d += 1
            if i == len(g.adj[v]):
                break
            v = g.adj[v][i]
            if mark[v] == s:
                break
            mark[v] = s
        out.add(v, d, p)
    return out^


def walks(name: String, g: Graph, r: Int, next_nodes: Int, samples: Int) raises:
    var out = Ends()
    if samples == 0:
        var used = List[Bool](length=g.size(), fill=False)
        used[r] = True
        exact(g, r, 0, 1.0, used, out)
    else:
        out = sampled(g, r, samples)
    var of = "?"
    if next_nodes > 0:
        of = two(log2(Float64(next_nodes)))
    print(
        name, " walk on", g.size(), "nodes:  H(node)", two(out.bits()), " log2 next", of,
        " nodes hit", len(out.weight), " mean length", two(out.length),
        "(exact)" if samples == 0 else "(sampled " + String(samples) + ")",
    )


def report(name: String, stages: List[Stage], g7: Int) raises:
    for k in range(len(stages)):
        shape(name + " G" + String(k + 1), stages[k].graph)
    for k in range(len(stages)):
        var g = stages[k].graph.copy()
        var following = stages[k + 1].graph.size() if k + 1 < len(stages) else g7
        if k + 1 < 6:
            walks(name, g, stages[k].root, following, 0)
        else:
            walks(name, g, stages[k].root, following, 400000)
            walks(name, g, stages[k].root, following, 4000000)


def main() raises:
    seed(1)
    # |G7| of 0^w is not exactly known: 566182 to 566198.
    report("0^w ", ours(6, False), 566182)
    report("01^w", ours(6, True), 0)
    for k in range(3, 12):
        shape("tree G" + String(k), undirected(kept_tree(k)))
    for k in range(3, 12):
        var t = kept_tree(k)
        var used = List[Bool](length=t.size(), fill=False)
        used[0] = True
        var out = Ends()
        exact(t, 0, 0, 1.0, used, out)
        print("tree walk on", t.size(), " H(node)", two(out.bits()), " log2 next", k, " mean length", two(out.length))
    shape("random", random_graph(1189, 2115))
