"""Every graph of every history to G6, built from walks by following every choice,
against `unfold`, birth arrows too.

G2..G5 come from one queue of steps, served in random order. A walk on a graph G
from x takes every stay and edge, and each step is an edge of U(G, x). A node, as
soon as it is made, is jumped from: walks start on it, on its graph as far as that
has been made. A walk can only use the edges its graph has so far, and a new edge
wakes the walks standing at its ends. So no walk is taken twice and no graph is
finished before the next is started.

G6 takes hundreds of millions of walks, so each G5 is walked from every node depth
first. A walk then costs one `or`: all its next steps at once.

Run from research//: mojo run -I mojo mojo/check_walk_graphs.mojo
"""

from std.bit import count_trailing_zeros, pop_count
from std.random import random_ui64, seed
from std.testing import assert_equal

from std.time import perf_counter_ns

from unfolding.graph import Graph, unfold

comptime LAST = 5
"""The one queue builds to G_LAST; G_(LAST+1) is walked depth first, keeping no walk."""


@fieldwise_init
struct Walk(ImplicitlyCopyable, Movable):
    """A path on G from x: the graph U(G, x) it records in, the nodes it has passed
    and its length. It is kept at the node of G it ends on. G1..G5 have at most 60
    nodes, so one word holds the set."""

    var into: Int32
    var length: Int32
    var passed: UInt64


struct Built(Movable):
    """One graph of one history, as far as walks have made it."""

    var level: Int
    """The k of G_k."""
    var parent: Int
    """The graph this one is the unfolding of."""
    var below: List[Int]
    var depth: List[Int]
    var found: Dict[Int, Int]
    """Depth * 64 + node below -> node."""
    var near: List[List[Int]]
    var born: List[List[Int]]
    """The heads of the birth arrows out of each node."""
    var child: List[Int]
    """The unfolding about each node, below G_LAST."""
    var ending: List[List[Walk]]
    """The walks on this graph that end at each node."""

    def __init__(out self, level: Int, parent: Int):
        self.level = level
        self.parent = parent
        self.below = List[Int]()
        self.depth = List[Int]()
        self.found = Dict[Int, Int]()
        self.near = List[List[Int]]()
        self.born = List[List[Int]]()
        self.child = List[Int]()
        self.ending = List[List[Walk]]()


@fieldwise_init
struct Step(ImplicitlyCopyable, Movable):
    """Walk `walk` of those ending on node `end` of graph `graph` goes on to node
    `to`, or stays."""

    var graph: Int32
    var walk: Int32
    var end: UInt8
    var to: UInt8


struct Cascade(Movable):
    var graphs: List[Built]
    var walks: Int
    var queue: List[Step]
    var waiting: List[Int]
    """Steps not yet taken on the graphs of each level."""
    var early: Int
    """Steps taken on G_k while some graph G_(k-1) still had steps waiting."""

    def __init__(out self) raises:
        self.graphs = List[Built]()
        self.walks = 0
        self.queue = List[Step]()
        self.waiting = List[Int](length=LAST + 1, fill=0)
        self.early = 0
        self.graphs.append(Built(1, -1))
        _ = self.add(0, 0, 0)

    def add(mut self, g: Int, below: Int, depth: Int) raises -> Int:
        """A new node of graph g, jumped from at once."""
        var y = len(self.graphs[g].below)
        var level = self.graphs[g].level
        self.graphs[g].below.append(below)
        self.graphs[g].depth.append(depth)
        self.graphs[g].near.append(List[Int]())
        self.graphs[g].born.append(List[Int]())
        self.graphs[g].ending.append(List[Walk]())
        self.graphs[g].child.append(-1)
        if level < LAST:
            assert_equal(y < 64, True, "a walked graph past one word")
            var into = len(self.graphs)
            self.graphs[g].child[y] = into
            self.graphs.append(Built(level + 1, g))
            self.arrive(y, Walk(Int32(into), 0, UInt64(1) << UInt64(y)))
        return y

    def push(mut self, g: Int, end: Int, walk: Int, to: Int):
        self.queue.append(Step(Int32(g), Int32(walk), UInt8(end), UInt8(to)))
        self.waiting[self.graphs[g].level] += 1

    def arrive(mut self, end: Int, walk: Walk):
        """A new walk, and every step open to it now."""
        var g = self.graphs[Int(walk.into)].parent
        var id = len(self.graphs[g].ending[end])
        self.graphs[g].ending[end].append(walk)
        self.walks += 1
        self.push(g, end, id, end)  # a stay
        var near = self.graphs[g].near[end].copy()
        for w in near:
            self.push(g, end, id, w)

    def node(mut self, g: Int, below: Int, depth: Int) raises -> Int:
        """The node of graph g over `below`, made if new."""
        var key = depth * 64 + below
        if key in self.graphs[g].found:
            return self.graphs[g].found[key]
        var y = self.add(g, below, depth)
        self.graphs[g].found[key] = y
        return y

    def edge(mut self, g: Int, a: Int, b: Int) raises:
        """An arrow of graph g born from a to b; a new one wakes the walks at its ends."""
        if b in self.graphs[g].near[a]:
            # however often it is walked, an edge is born one way
            assert_equal(b in self.graphs[g].born[a], True, "born both ways")
            return
        self.graphs[g].near[a].append(b)
        self.graphs[g].near[b].append(a)
        self.graphs[g].born[a].append(b)
        for walk in range(len(self.graphs[g].ending[a])):
            self.push(g, a, walk, b)
        for walk in range(len(self.graphs[g].ending[b])):
            self.push(g, b, walk, a)

    def run(mut self) raises:
        """Takes the waiting steps, in random order, until none is left."""
        while self.queue:
            var i = Int(random_ui64(0, UInt64(len(self.queue) - 1)))
            var step = self.queue[i]
            var last = self.queue.pop()
            if i < len(self.queue):
                self.queue[i] = last
            var g = Int(step.graph)
            var end = Int(step.end)
            var to = Int(step.to)
            var walk = self.graphs[g].ending[end][Int(step.walk)]
            var h = Int(walk.into)
            var k = self.graphs[g].level
            var length = Int(walk.length)
            self.waiting[k] -= 1
            if self.waiting[k - 1]:
                self.early += 1
            var a = self.node(h, end, length)
            var b = self.node(h, to, length + 1)
            # A stay is born pointing down; a lifted edge keeps the arrow of the edge
            # walked, whichever way the walk crossed it.
            if end == to or to in self.graphs[g].born[end]:
                self.edge(h, a, b)
            else:
                self.edge(h, b, a)
            var bit = UInt64(1) << UInt64(to)
            if not walk.passed & bit:
                self.arrive(to, Walk(walk.into, walk.length + 1, walk.passed | bit))


def before(a: List[Int], b: List[Int]) -> Bool:
    for i in range(len(a)):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def walk_all(
    near: List[UInt64], v: Int, passed: UInt64, length: Int, mut edges: List[UInt64],
) -> Int:
    """Every walk on from a path that ends at v. `edges[d * 64 + u]` gathers the w
    with an edge ud - w(d+1): the stay and the neighbours of each end. Returns the
    paths walked."""
    edges[length * 64 + v] |= near[v] | (UInt64(1) << UInt64(v))
    var paths = 1
    var on = near[v] & ~passed
    while on:
        var w = Int(count_trailing_zeros(on))
        on &= on - 1
        paths += walk_all(near, w, passed | (UInt64(1) << UInt64(w)), length + 1, edges)
    return paths


struct Counts(Movable):
    """What the comparison has seen of G2..G6, at index k - 2."""

    var graphs: List[Int]
    var fewest: List[Int]
    var most: List[Int]
    var nodes: Int
    var edges: Int
    var paths: Int
    """Paths walked on the graphs of G5."""
    var zeros: List[Tuple[Int, Int]]
    """Nodes and edges of each graph of the history 0^w."""
    var ones: List[Tuple[Int, Int]]
    """And of 01^w."""

    def __init__(out self):
        self.graphs = List[Int](length=LAST, fill=0)
        self.fewest = List[Int](length=LAST, fill=Int.max)
        self.most = List[Int](length=LAST, fill=0)
        self.nodes = 0
        self.edges = 0
        self.paths = 0
        self.zeros = List[Tuple[Int, Int]]()
        self.ones = List[Tuple[Int, Int]]()

    def add(mut self, k: Int, nodes: Int, edges: Int, zero: Bool, one: Bool):
        """One G_k."""
        var i = k - 2
        self.graphs[i] += 1
        self.fewest[i] = min(self.fewest[i], nodes)
        self.most[i] = max(self.most[i], nodes)
        self.nodes += nodes
        self.edges += edges
        if zero:
            self.zeros.append((nodes, edges))
        if one:
            self.ones.append((nodes, edges))


def last_graphs(
    c: Cascade, g: Int, graph: Graph, names: List[Int], words: List[List[Int]],
    zero: Int, one: Int, mut counts: Counts,
) raises:
    """G6 about every node of `graph`, which is the G5 the cascade built as graph g,
    walked on the cascade's own edges and compared with `unfold`."""
    var n = len(names)
    var near = List[UInt64](length=n, fill=0)
    var born = List[UInt64](length=n, fill=0)
    for y in range(n):
        for z in c.graphs[g].near[y]:
            near[names[y]] |= UInt64(1) << UInt64(names[z])
        for z in c.graphs[g].born[y]:
            born[names[y]] |= UInt64(1) << UInt64(names[z])
    for r in range(n):
        var edges = List[UInt64](length=n * 64, fill=0)
        counts.paths += walk_all(near, r, UInt64(1) << UInt64(r), 0, edges)
        var u = unfold(graph, r)
        var walked = 0
        for e in edges:
            walked += Int(pop_count(e))
        var index = Dict[Int, Int]()
        for y in range(u.graph.size()):
            index[u.depth[y] * 64 + u.vertex[y]] = y
        var twice = 0
        for y in range(u.graph.size()):
            twice += len(u.graph.adj[y])
            var a = u.vertex[y]
            var d = u.depth[y]
            for z in u.graph.adj[y]:
                if u.depth[z] != d + 1:
                    continue
                var b = u.vertex[z]
                assert_equal(Bool(edges[d * 64 + a] & (UInt64(1) << UInt64(b))), True, "edge not walked")
                # a stay points down, a lifted edge as the edge walked
                var down = a == b or Bool(born[a] & (UInt64(1) << UInt64(b)))
                var upper = words[a].copy()
                upper.append(d)
                var lower = words[b].copy()
                lower.append(d + 1)
                assert_equal(down, before(upper, lower), "birth direction")
        assert_equal(walked, twice // 2, "no edge walked that unfold lacks")
        # every node has an edge, so the edges give the nodes
        var at = List[UInt64](length=n + 1, fill=0)
        for d in range(n):
            for a in range(n):
                var to = edges[d * 64 + a]
                if to:
                    at[d] |= UInt64(1) << UInt64(a)
                    at[d + 1] |= to
        var nodes = 0
        for level in at:
            nodes += Int(pop_count(level))
        assert_equal(nodes, u.graph.size(), "nodes")
        counts.add(LAST + 1, nodes, walked, r == zero, r == one)


def compare(
    c: Cascade, g: Int, graph: Graph, names: List[Int], words: List[List[Int]],
    zero: Int, one: Int, mut counts: Counts,
) raises:
    """Every unfolding of `graph`, which is graph g of the cascade with its nodes
    numbered by `names`, and on up. `zero` and `one` are the next root of 0^w and of
    01^w, or -1 once this history has left them."""
    var k = c.graphs[g].level
    for x in range(len(names)):
        var r = names[x]
        var u = unfold(graph, r)
        ref got = c.graphs[c.graphs[g].child[x]]
        var index = Dict[Int, Int]()
        var next_words = List[List[Int]]()
        var next_zero = -1
        var next_one = -1
        for y in range(u.graph.size()):
            index[u.depth[y] * 64 + u.vertex[y]] = y
            var word = words[u.vertex[y]].copy()
            word.append(u.depth[y])
            next_words.append(word^)
            # 0^w stays on the node over the root at depth 0, and 01^w at depth 1
            if u.vertex[y] == r and u.depth[y] == 0 and r == zero:
                next_zero = y
            if u.vertex[y] == r and u.depth[y] == 1 and r == one:
                next_one = y
        assert_equal(len(got.below), u.graph.size(), "nodes")
        # a node is made once for each (node below, depth), so the names differ
        var next_names = List[Int]()
        for y in range(len(got.below)):
            next_names.append(index[got.depth[y] * 64 + names[got.below[y]]])
        var twice = 0
        for y in range(len(got.below)):
            var a = next_names[y]
            assert_equal(len(got.near[y]), len(u.graph.adj[a]), "degree")
            for z in got.near[y]:
                var b = next_names[z]
                assert_equal(u.graph.has_edge(a, b), True, "edge")
                # born where the first letter that differs increases
                assert_equal(z in got.born[y], before(next_words[a], next_words[b]), "birth direction")
                twice += 1
        counts.add(k + 1, len(got.below), twice // 2, r == zero, r == one)
        var child = c.graphs[g].child[x]
        if k + 1 < LAST:
            compare(c, child, u.graph, next_names, next_words, next_zero, next_one, counts)
        else:
            last_graphs(c, child, u.graph, next_names, next_words, next_zero, next_one, counts)


def main() raises:
    seed(1)
    var start = perf_counter_ns()
    var c = Cascade()
    c.run()
    print("built", len(c.graphs), "graphs from", c.walks, "walks, random order;", c.early, "steps taken early")
    var counts = Counts()
    compare(c, 0, Graph(1), [0], [[0]], 0, 0, counts)
    print(counts.paths, "paths walked on G5;", (perf_counter_ns() - start) // 1000000, "ms with the comparison")
    for i in range(LAST):
        print(
            "G" + String(i + 2) + ":", counts.graphs[i], "graphs, nodes", counts.fewest[i], "to", counts.most[i],
            "| 0^w", counts.zeros[i][0], "nodes", counts.zeros[i][1], "edges",
            "| 01^w", counts.ones[i][0], "nodes", counts.ones[i][1], "edges",
        )
    print("all match unfold, birth arrows too:", counts.nodes, "nodes,", counts.edges, "edges")

    # the counts the notes give: findings.md, "Nodes along", and growth-constant.md
    var graphs: List[Int] = [1, 2, 10, 126, 5948]
    var zero_nodes: List[Int] = [2, 5, 12, 59, 1189]
    var zero_edges: List[Int] = [1, 4, 13, 79, 2115]
    var one_nodes: List[Int] = [2, 5, 13, 42, 365]
    var one_edges: List[Int] = [1, 4, 13, 51, 586]
    var fewest: List[Int] = [2, 5, 12, 41, 319]
    var most: List[Int] = [2, 5, 13, 60, 1284]
    for i in range(LAST):
        assert_equal(counts.graphs[i], graphs[i], "graphs")
        assert_equal(counts.zeros[i][0], zero_nodes[i], "0^w nodes")
        assert_equal(counts.zeros[i][1], zero_edges[i], "0^w edges")
        assert_equal(counts.ones[i][0], one_nodes[i], "01^w nodes")
        assert_equal(counts.ones[i][1], one_edges[i], "01^w edges")
        if i > 1:  # the table starts at G4
            assert_equal(counts.fewest[i], fewest[i], "fewest nodes")
            assert_equal(counts.most[i], most[i], "most nodes")
    print("counts agree with the notes")
