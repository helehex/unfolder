"""Exact path-length sets D(v), much faster than plain enumeration.

Two reductions, both proved, neither assuming gap-freeness:

* Blocks. A path from r to v passes through the cut vertices between them in
  order, so D(v) = D(c) + D_B(c, v), a sumset, where B is the last 2-connected
  block on the way and c is where the path enters it. Only single blocks are
  ever enumerated.
* Twins. Swapping two vertices with the same neighbours is an automorphism. So
  only the lowest unused twin of a class need be tried, and every twin gets the
  union of the class's lengths.
"""

from .graph import Graph


struct LengthSets(Copyable, Movable):
    """One set of lengths 0 ..< size per vertex, as bitsets."""

    var size: Int
    var words: Int
    var bits: List[UInt64]

    def __init__(out self, size: Int):
        self.size = size
        self.words = (size + 63) // 64
        self.bits = List[UInt64](length=size * self.words, fill=0)

    @always_inline
    def has(self, v: Int, d: Int) -> Bool:
        return ((self.bits[v * self.words + (d >> 6)] >> UInt64(d & 63)) & 1) != 0

    @always_inline
    def add(mut self, v: Int, d: Int):
        self.bits[v * self.words + (d >> 6)] |= UInt64(1) << UInt64(d & 63)

    def merge(mut self, into: Int, source: Int):
        for k in range(self.words):
            self.bits[into * self.words + k] |= self.bits[source * self.words + k]

    def largest(self, v: Int) -> Int:
        """The longest length at v, or -1."""
        for d in range(self.size - 1, -1, -1):
            if self.has(v, d):
                return d
        return -1

    def smallest(self, v: Int) -> Int:
        for d in range(self.size):
            if self.has(v, d):
                return d
        return -1

    def count(self, v: Int) -> Int:
        var total = 0
        for d in range(self.size):
            total += 1 if self.has(v, d) else 0
        return total


@fieldwise_init
struct Block(Copyable, Movable):
    """A 2-connected block; `vertices[0]` is where paths from the root enter."""

    var vertices: List[Int]
    var edges: List[Tuple[Int, Int]]


def _tarjan(
    g: Graph,
    v: Int,
    parent: Int,
    mut time: Int,
    mut found: List[Int],
    mut low: List[Int],
    mut stack: List[Tuple[Int, Int]],
    mut out: List[Block],
):
    time += 1
    found[v] = time
    low[v] = time
    for w in g.adj[v]:
        if not found[w]:
            stack.append((v, w))
            _tarjan(g, w, v, time, found, low, stack, out)
            low[v] = min(low[v], low[w])
            if low[w] >= found[v]:
                var edges = List[Tuple[Int, Int]]()
                var vertices = List[Int]()
                vertices.append(v)
                var met = List[Bool](length=g.size(), fill=False)
                met[v] = True
                while True:
                    var e = stack.pop()
                    edges.append(e)
                    for x in [e[0], e[1]]:
                        if not met[x]:
                            met[x] = True
                            vertices.append(x)
                    if e[0] == v and e[1] == w:
                        break
                out.append(Block(vertices^, edges^))
        elif w != parent and found[w] < found[v]:
            stack.append((v, w))
            low[v] = min(low[v], found[w])


def blocks(g: Graph, r: Int) -> List[Block]:
    """The blocks of the component of r, each listed after the one above it."""
    var time = 0
    var found = List[Int](length=g.size(), fill=0)
    var low = List[Int](length=g.size(), fill=0)
    var stack = List[Tuple[Int, Int]]()
    var out = List[Block]()
    _tarjan(g, r, -1, time, found, low, stack, out)
    out.reverse()
    return out^


def _walk(g: Graph, before: List[Int], v: Int, d: Int, mut used: List[Bool], mut seen: LengthSets):
    seen.add(v, d)
    for w in g.adj[v]:
        if not used[w] and (before[w] < 0 or used[before[w]]):
            used[w] = True
            _walk(g, before, w, d + 1, used, seen)
            used[w] = False


def _enumerate(g: Graph) -> LengthSets:
    """D(v) from vertex 0, trying only the lowest unused twin."""
    var n = g.size()
    var masks = List[List[Bool]]()
    for v in range(n):
        var row = List[Bool](length=n, fill=False)
        for w in g.adj[v]:
            row[w] = True
        masks.append(row^)
    # before[v]: the next lower twin of v, or -1. The start has no twins here.
    var before = List[Int](length=n, fill=-1)
    for v in range(2, n):
        for u in range(v - 1, 0, -1):
            var same = len(g.adj[u]) == len(g.adj[v])
            if same:
                for w in g.adj[u]:
                    if not masks[v][w]:
                        same = False
                        break
            if same:
                before[v] = u
                break
    var seen = LengthSets(n)
    var used = List[Bool](length=n, fill=False)
    used[0] = True
    _walk(g, before, 0, 0, used, seen)
    # Spread each class's union over the class.
    for v in range(n - 1, -1, -1):
        if before[v] >= 0:
            seen.merge(before[v], v)
    for v in range(n):
        if before[v] >= 0:
            seen.merge(v, before[v])
    return seen^


def exact_lengths(g: Graph, r: Int) -> LengthSets:
    """D(v) for every vertex of the component of r."""
    var out = LengthSets(g.size())
    out.add(r, 0)
    compose(g, r, out, g.size())
    return out^


def compose(g: Graph, r: Int, mut out: LengthSets, limit: Int):
    """Extend `out` block by block, outwards from r, enumerating the blocks of at
    most `limit` vertices. Larger blocks keep whatever `out` already holds, so a
    witness search can supply them."""
    var n = g.size()
    var local = List[Int](length=n, fill=-1)
    for block in blocks(g, r):
        var m = len(block.vertices)
        if m > limit:
            continue
        for i in range(m):
            local[block.vertices[i]] = i
        var sub = Graph(m)
        for e in block.edges:
            sub.add_edge(local[e[0]], local[e[1]])
        var inner = _enumerate(sub)
        var c = block.vertices[0]
        for a in range(n):
            if not out.has(c, a):
                continue
            for i in range(1, m):
                for b in range(m):
                    if inner.has(i, b):
                        out.add(block.vertices[i], a + b)
