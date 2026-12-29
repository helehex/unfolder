"""Unfoldings that differ in what a walk's clock reads (docs/other-rules/clocks.md).

A lasso of L steps from r is at vertex v_i after i of them. Each rule merges the
positions (v_i, clock(i, L)) and keeps each step as an edge. STEPS is U itself.
"""

from unfolding.graph import Graph

comptime STEPS = 0
"""i, the steps taken: U."""
comptime FRACTION = 1
"""i / L: every lasso takes one unit of time."""
comptime ENDS = 2
"""i while unfinished, one reading for every finished walk."""
comptime LEFT = 3
"""L - i, the steps still to go: every lasso ends at the same moment."""
comptime BOTH = 4
"""(i, L) after the common start: positions merge only between lassos of one
length."""
comptime CYCLE = 5
"""i mod `period`: a clock with a fixed number of readings."""
comptime RULES = 6

comptime END = 1 << 30
"""The ENDS reading of a finished walk, later than any step count."""


@fieldwise_init
struct Reading(Copyable, Movable):
    """What the clock shows: `a`, or a / b under FRACTION, or (a, b) under BOTH."""

    var a: Int
    var b: Int


def _gcd(a: Int, b: Int) -> Int:
    return a if b == 0 else _gcd(b, a % b)


def reading(rule: Int, i: Int, length: Int, period: Int = 2) -> Reading:
    if rule == STEPS:
        return Reading(i, 1)
    if rule == FRACTION:
        var c = _gcd(i, length)
        return Reading(i // c, length // c)
    if rule == ENDS:
        return Reading(i if i < length else END, 1)
    if rule == LEFT:
        return Reading(length - i, 1)
    if rule == BOTH:
        return Reading(i, length if i else 0)
    return Reading(i % period, 1)


def _earlier(rule: Int, x: Reading, y: Reading) -> Bool:
    if rule == FRACTION:
        return x.a * y.b < y.a * x.b
    return x.a < y.a or (x.a == y.a and x.b < y.b)


@fieldwise_init
struct Timed(Movable):
    """An unfolding. Node i is (vertex[i], clock[i]), numbered by reading, then
    by vertex."""

    var graph: Graph
    var vertex: List[Int]
    var clock: List[Reading]
    var root: Int
    """The start of the longest lasso. Only LEFT has other starts."""
    var longest: Int
    """The number of steps of the longest lasso of G."""
    var alive: List[Bool]
    """True when a self-avoiding path ends on the node; else only lassos do."""


struct _Merge(Movable):
    """The nodes and edges met so far."""

    var rule: Int
    var period: Int
    var n: Int
    var index: Dict[Int, Int]
    var vertex: List[Int]
    var clock: List[Reading]
    var seen: Dict[Int, Bool]
    var tail: List[Int]
    var head: List[Int]
    var root: Int
    var longest: Int
    var alive: List[Bool]

    def __init__(out self, rule: Int, period: Int, n: Int):
        var index = Dict[Int, Int]()
        var vertex = List[Int]()
        var clock = List[Reading]()
        var seen = Dict[Int, Bool]()
        var tail = List[Int]()
        var head = List[Int]()
        var alive = List[Bool]()
        self.alive = alive^
        self.rule = rule
        self.period = period
        self.n = n
        self.index = index^
        self.vertex = vertex^
        self.clock = clock^
        self.seen = seen^
        self.tail = tail^
        self.head = head^
        self.root = 0
        self.longest = 0

    def node(mut self, v: Int, i: Int, length: Int) raises -> Int:
        var t = reading(self.rule, i, length, self.period)
        # v < n; the parts of a reading are at most n (or `period`), or END
        var key = (t.a * (self.n + self.period) + t.b) * self.n + v
        if key not in self.index:
            self.index[key] = len(self.vertex)
            self.vertex.append(v)
            self.clock.append(t^)
            self.alive.append(False)
        return self.index[key]

    def lasso(mut self, path: List[Int], w: Int) raises:
        """The walk along `path` closed by one step to w, a vertex on it."""
        var length = len(path)
        var last = self.node(path[0], 0, length)
        if length > self.longest:
            self.longest = length
            self.root = last
        self.alive[last] = True
        for i in range(1, length + 1):
            var next = self.node(path[i] if i < length else w, i, length)
            var key = (last << 32) + next
            if key not in self.seen:
                self.seen[key] = True
                self.tail.append(last)
                self.head.append(next)
            if i < length:
                self.alive[next] = True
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


def unfold_by(rule: Int, g: Graph, r: Int, period: Int = 2) raises -> Timed:
    """The unfolding of G about r under `rule`, G connected. Exhaustive, so only
    for small graphs."""
    var n = g.size()
    var m = _Merge(rule, period, n)
    var path: List[Int] = [r]
    var used = List[Bool](length=n, fill=False)
    used[r] = True
    _walk(g, path, used, m)

    var order = List[Int]()
    for i in range(len(m.vertex)):
        var low = 0
        var high = len(order)
        while low < high:
            var mid = (low + high) // 2
            var j = order[mid]
            var before = _earlier(rule, m.clock[j], m.clock[i])
            if before or (not _earlier(rule, m.clock[i], m.clock[j]) and m.vertex[j] < m.vertex[i]):
                low = mid + 1
            else:
                high = mid
        order.insert(low, i)
    var place = List[Int](length=len(order), fill=0)
    for k in range(len(order)):
        place[order[k]] = k

    var h = Graph(len(order))
    var joined = Dict[Int, Bool]()
    for e in range(len(m.tail)):
        var a = place[m.tail[e]]
        var b = place[m.head[e]]
        # CYCLE walks an edge in both directions, and can stay on one node.
        var key = (min(a, b) << 32) + max(a, b)
        if a != b and key not in joined:
            joined[key] = True
            h.add_edge(a, b)
    var vertex = List[Int]()
    var clock = List[Reading]()
    var alive = List[Bool]()
    for i in order:
        alive.append(m.alive[i])
        vertex.append(m.vertex[i])
        clock.append(m.clock[i].copy())
    return Timed(h^, vertex^, clock^, place[m.root], m.longest, alive^)
