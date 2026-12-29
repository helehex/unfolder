"""Unfolding without stays, from one edge (../docs/other-rules/no-stay.md).

U'(G, r) has the edges ud - w(d+1) for d in D(u) and w a neighbour of u.
This checks, from the one edge:

1. U(G, r) is U'(G, r) with one pendant leaf added on each node where a path
   ends, for every (history, root) pair up to G'5;
2. the sizes of every history up to G'6, with stays and without;
3. whether some history has a gap: two path lengths to a vertex with a
   missing length of the same parity between them, from any root.

Run `mojo run -I mojo experiments/no_stay.mojo` from `research/`.
Tested with Mojo 1.3.0.
"""

from unfolding.graph import Graph, path_lengths, unfold, unfold_without_stays


def check_leaves(g: Graph, r: Int) raises:
    """U(G, r) minus its pendant wrong-parity nodes is U'(G, r), and each node
    of U' where a path ends carries exactly one of them."""
    var lengths = path_lengths(g, r)
    var full = unfold(g, r)
    var bare = unfold_without_stays(g, r).graph.copy()
    var dist = List[Int](length=g.size(), fill=-1)
    for i in range(len(full.vertex)):
        if dist[full.vertex[i]] < 0:
            dist[full.vertex[i]] = full.depth[i]
    var index = List[Int](length=full.graph.size(), fill=-1)
    var kept = 0
    for i in range(full.graph.size()):
        if (full.depth[i] - dist[full.vertex[i]]) % 2 == 0:
            index[i] = kept
            kept += 1
    if kept != bare.size():
        raise Error("core has the wrong size")
    var edges = 0
    for i in range(full.graph.size()):
        var v = full.vertex[i]
        var d = full.depth[i]
        if index[i] < 0:
            if len(full.graph.adj[i]) != 1:
                raise Error("a wrong-parity node is not a leaf")
            var p = full.graph.adj[i][0]
            if full.vertex[p] != v or full.depth[p] != d - 1:
                raise Error("a leaf hangs on the wrong node")
        else:
            var leaves = 0
            for j in full.graph.adj[i]:
                if index[j] < 0:
                    leaves += 1
                else:
                    edges += 1
                    if not bare.has_edge(index[i], index[j]):
                        raise Error("an edge of the core is missing")
            var alive = d < g.size() and lengths[v][d]
            if leaves != Int(alive):
                raise Error("wrong number of leaves")
    var bare_edges = 0
    for row in bare.adj:
        bare_edges += len(row)
    if edges != bare_edges:
        raise Error("edge counts differ")


def has_gap(lengths: List[List[Bool]]) -> Bool:
    for row in lengths:
        var first = -1
        var last = -1
        var count = 0
        for d in range(len(row)):
            if row[d]:
                if first < 0:
                    first = d
                last = d
                count += 1
        if count > 0 and count != (last - first) // 2 + 1:
            return True
    return False


struct Tally(Movable):
    var low: List[Int]
    var high: List[Int]
    var origin: List[Int]
    var pairs: List[Int]
    var gaps: List[Int]

    def __init__(out self):
        self.low = List[Int](length=8, fill=1 << 40)
        self.high = List[Int](length=8, fill=0)
        self.origin = List[Int](length=8, fill=0)
        self.pairs = List[Int](length=8, fill=0)
        self.gaps = List[Int](length=8, fill=0)


def visit(g: Graph, k: Int, last: Int, at_origin: Bool, mut t: Tally) raises:
    """g is G'_k. Records its size, then tries every root."""
    t.low[k] = min(t.low[k], g.size())
    t.high[k] = max(t.high[k], g.size())
    if at_origin:
        t.origin[k] = g.size()
    if k >= last:
        return
    for r in range(g.size()):
        var lengths = path_lengths(g, r)
        t.pairs[k] += 1
        t.gaps[k] += Int(has_gap(lengths))
        if k <= 4:
            check_leaves(g, r)
        visit(unfold_without_stays(g, r).graph, k + 1, last, at_origin and r == 0, t)


def main() raises:
    var edge = Graph(2)
    edge.add_edge(0, 1)
    var t = Tally()
    visit(edge, 1, 6, True, t)
    for k in range(1, 7):
        print(
            "G'" + String(k) + ": always-origin history", t.origin[k],
            " all histories", t.low[k], "to", t.high[k],
        )
    for k in range(1, 6):
        print("roots of G'" + String(k) + ":", t.pairs[k], "pairs,", t.gaps[k], "with a gap")
