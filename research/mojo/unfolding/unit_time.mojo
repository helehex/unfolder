"""Unfolding in unit time (docs/unit-time.md): every lasso takes one unit of time.

U1(G, r) takes the lassos of G from r (a walk may stay put). A lasso of L steps
is at its i-th vertex at time i / L, and equal (vertex, time) pairs are merged.
Every path is the start of a lasso, so paths add nothing.
"""

from unfolding.graph import Graph


@fieldwise_init
struct UnitUnfolding(Movable):
    """U1(G, r). Node i is the pair (vertex[i], num[i] / den[i]), in lowest terms.

    Nodes are numbered by time, then by vertex, so node 0 is the root (r, 0).
    """

    var graph: Graph
    var vertex: List[Int]
    var num: List[Int]
    var den: List[Int]

    def time(self, i: Int) -> String:
        if self.den[i] == 1:
            return String(self.num[i])
        return String(self.num[i], "/", self.den[i])


def _gcd(a: Int, b: Int) -> Int:
    return a if b == 0 else _gcd(b, a % b)


struct _Merge(Movable):
    """The nodes and edges met so far."""

    var n: Int
    var index: Dict[Int, Int]
    var vertex: List[Int]
    var num: List[Int]
    var den: List[Int]
    var seen: Dict[Int, Bool]
    var tail: List[Int]
    var head: List[Int]

    def __init__(out self, n: Int):
        var index = Dict[Int, Int]()
        var vertex = List[Int]()
        var num = List[Int]()
        var den = List[Int]()
        var seen = Dict[Int, Bool]()
        var tail = List[Int]()
        var head = List[Int]()
        self.n = n
        self.index = index^
        self.vertex = vertex^
        self.num = num^
        self.den = den^
        self.seen = seen^
        self.tail = tail^
        self.head = head^

    def node(mut self, v: Int, i: Int, length: Int) raises -> Int:
        var c = _gcd(i, length)
        var p = i // c
        var q = length // c
        # p <= q <= n
        var key = v + self.n * (p + (self.n + 1) * q)
        if key not in self.index:
            self.index[key] = len(self.vertex)
            self.vertex.append(v)
            self.num.append(p)
            self.den.append(q)
        return self.index[key]

    def lasso(mut self, path: List[Int], w: Int) raises:
        """The walk along `path` closed by one step to w, a vertex on it."""
        var length = len(path)
        var last = self.node(path[0], 0, length)
        for i in range(1, length + 1):
            var next = self.node(path[i] if i < length else w, i, length)
            # there are at most n^3 nodes
            var key = last * self.n * self.n * self.n + next
            if key not in self.seen:
                self.seen[key] = True
                self.tail.append(last)
                self.head.append(next)
            last = next


def _walk(g: Graph, mut path: List[Int], mut used: List[Bool], mut m: _Merge) raises:
    var u = path[len(path) - 1]
    m.lasso(path, u)  # the stay
    for w in g.adj[u]:
        if used[w]:
            m.lasso(path, w)
        else:
            used[w] = True
            path.append(w)
            _walk(g, path, used, m)
            _ = path.pop()
            used[w] = False


def unfold_unit(g: Graph, r: Int) raises -> UnitUnfolding:
    """U1(G, r), for a connected graph G. Exhaustive, so only for small graphs."""
    var n = g.size()
    var m = _Merge(n)
    var path: List[Int] = [r]
    var used = List[Bool](length=n, fill=False)
    used[r] = True
    _walk(g, path, used, m)

    # Renumber by time, then vertex.
    var order = List[Int]()
    for i in range(len(m.vertex)):
        var at = len(order)
        while at > 0:
            var j = order[at - 1]
            var later = m.num[j] * m.den[i] - m.num[i] * m.den[j]
            if later < 0 or (later == 0 and m.vertex[j] < m.vertex[i]):
                break
            at -= 1
        order.insert(at, i)
    var place = List[Int](length=len(order), fill=0)
    for k in range(len(order)):
        place[order[k]] = k

    var h = Graph(len(order))
    for e in range(len(m.tail)):
        h.add_edge(place[m.tail[e]], place[m.head[e]])
    var vertex = List[Int]()
    var num = List[Int]()
    var den = List[Int]()
    for i in order:
        vertex.append(m.vertex[i])
        num.append(m.num[i])
        den.append(m.den[i])
    return UnitUnfolding(h^, vertex^, num^, den^)
