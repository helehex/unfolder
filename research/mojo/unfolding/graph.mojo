"""Graphs, path-length sets D(v), and the unfolding U(G, r).

U(G, r) is the image of the tree of paths and lassos under
walk -> (end vertex, length). Its edges are (u, d) - (w, d + 1) for
d in D(u) and w in the closed neighbourhood N[u].
"""


struct Graph(Copyable, Movable):
    """A finite simple graph on vertices 0 .. size() - 1."""

    var adj: List[List[Int]]

    def __init__(out self, n: Int):
        self.adj = List[List[Int]]()
        for _ in range(n):
            self.adj.append(List[Int]())

    def size(self) -> Int:
        return len(self.adj)

    def add_edge(mut self, a: Int, b: Int):
        self.adj[a].append(b)
        self.adj[b].append(a)

    def has_edge(self, a: Int, b: Int) -> Bool:
        for x in self.adj[a]:
            if x == b:
                return True
        return False


@fieldwise_init
struct Unfolding(Movable):
    """U(G, r). Node i is the pair (vertex[i], depth[i]).

    Nodes are numbered by depth, then by vertex, so if G is numbered this way
    too, the numbering is the colexicographic order on depth words.
    """

    var graph: Graph
    var vertex: List[Int]
    var depth: List[Int]
    var copy: List[Bool]
    """True on the first node over each vertex, (v, dist(r, v)). When G is
    two-colourable these nodes form a copy of G."""
    var alive: List[Bool]
    """True when a self-avoiding path ends on the node. The rest are dead:
    only lassos end there."""


def _walk(g: Graph, v: Int, d: Int, mut used: List[Bool], mut seen: List[List[Bool]]):
    seen[v][d] = True
    for w in g.adj[v]:
        if not used[w]:
            used[w] = True
            _walk(g, w, d + 1, used, seen)
            used[w] = False


def path_lengths(g: Graph, r: Int) -> List[List[Bool]]:
    """`result[v][d]` is True when a self-avoiding path of length d goes r -> v.

    Exhaustive, so only for small graphs.
    """
    var n = g.size()
    var seen = List[List[Bool]]()
    for _ in range(n):
        seen.append(List[Bool](length=n, fill=False))
    var used = List[Bool](length=n, fill=False)
    used[r] = True
    _walk(g, r, 0, used, seen)
    return seen^


def unfold(g: Graph, r: Int) -> Unfolding:
    """U(G, r), for a connected graph G."""
    return unfold_from(g, r, path_lengths(g, r))


def unfold_from(g: Graph, r: Int, lengths: List[List[Bool]]) -> Unfolding:
    """U(G, r) from the sets D(v) already known, in time linear in the result.

    `lengths` is what `path_lengths(g, r)` returns, for example read from the
    store. No path is searched.
    """
    var n = g.size()
    # the lengths run below `span`: n for paths, more for rules whose walks revisit
    var span = 0
    for row in lengths:
        span = max(span, len(row))

    # present[d * n + v]: (v, d) is a node.
    var present = List[Bool](length=(span + 1) * n, fill=False)
    present[r] = True
    for u in range(n):
        for d in range(span):
            if d < len(lengths[u]) and lengths[u][d]:
                present[(d + 1) * n + u] = True
                for w in g.adj[u]:
                    present[(d + 1) * n + w] = True

    var index = List[Int](length=(span + 1) * n, fill=-1)
    var vertex = List[Int]()
    var depth = List[Int]()
    for d in range(span + 1):
        for v in range(n):
            if present[d * n + v]:
                index[d * n + v] = len(vertex)
                vertex.append(v)
                depth.append(d)

    var h = Graph(len(vertex))
    for u in range(n):
        for d in range(span):
            if d < len(lengths[u]) and lengths[u][d]:
                var a = index[d * n + u]
                h.add_edge(a, index[(d + 1) * n + u])
                for w in g.adj[u]:
                    # Each edge is added once, from its shallower end.
                    h.add_edge(a, index[(d + 1) * n + w])

    # The first depth seen at a vertex is its distance from r.
    var copy = List[Bool](length=len(vertex), fill=False)
    var met = List[Bool](length=n, fill=False)
    for i in range(len(vertex)):
        if not met[vertex[i]]:
            met[vertex[i]] = True
            copy[i] = True

    var alive = List[Bool](length=len(vertex), fill=False)
    for i in range(len(vertex)):
        if depth[i] < len(lengths[vertex[i]]):
            alive[i] = lengths[vertex[i]][depth[i]]

    return Unfolding(h^, vertex^, depth^, copy^, alive^)


def unfold_without_stays(g: Graph, r: Int) -> Unfolding:
    """U'(G, r), the rule without stays (docs/other-rules/no-stay.md): edges ud - w(d+1)
    for d in D(u) and w a neighbour of u. Numbered like `unfold`."""
    var n = g.size()
    var lengths = path_lengths(g, r)
    var present = List[Bool](length=(n + 1) * n, fill=False)
    present[r] = True
    for u in range(n):
        for d in range(n):
            if lengths[u][d]:
                for w in g.adj[u]:
                    present[(d + 1) * n + w] = True

    var index = List[Int](length=(n + 1) * n, fill=-1)
    var vertex = List[Int]()
    var depth = List[Int]()
    for d in range(n + 1):
        for v in range(n):
            if present[d * n + v]:
                index[d * n + v] = len(vertex)
                vertex.append(v)
                depth.append(d)

    var h = Graph(len(vertex))
    for u in range(n):
        for d in range(n):
            if lengths[u][d]:
                for w in g.adj[u]:
                    h.add_edge(index[d * n + u], index[(d + 1) * n + w])

    var copy = List[Bool](length=len(vertex), fill=False)
    var met = List[Bool](length=n, fill=False)
    var alive = List[Bool](length=len(vertex), fill=False)
    for i in range(len(vertex)):
        if not met[vertex[i]]:
            met[vertex[i]] = True
            copy[i] = True
        if depth[i] < n:
            alive[i] = lengths[vertex[i]][depth[i]]

    return Unfolding(h^, vertex^, depth^, copy^, alive^)
