"""The limit graph of the history 01^w, ball by ball.

The next root is always the stay leaf l at the origin, so the ball of radius R
of the next graph is made from paths of length < R in the ball of radius R - 1
of this one (docs/growth/limit.md, section 0). Unlike `graph.unfold`, only those
paths are enumerated, so balls go much further than whole graphs.

Depths are kept as bits of a UInt64, so radius < 63.
"""


@fieldwise_init
struct Ball(Copyable, Movable):
    """A ball about the origin, adjacency in compressed rows.

    Nodes are numbered by depth, then by the vertex they lie over, which is
    the colexicographic order on depth words.
    """

    var start: List[Int]
    """Neighbours of v are adj[start[v] : start[v + 1]]."""
    var adj: List[Int32]
    var depth: List[Int]
    var root: Int
    """The stay leaf at the origin: the next root."""

    def size(self) -> Int:
        return len(self.depth)

    def degree(self, v: Int) -> Int:
        return self.start[v + 1] - self.start[v]


def one_vertex() -> Ball:
    return Ball([0, 0], List[Int32](), [0], 0)


def _walk(
    ball: Ball,
    leaf: List[Bool],
    v: Int,
    d: Int,
    limit: Int,
    mut used: List[Bool],
    mut lengths: List[UInt64],
):
    lengths[v] |= UInt64(1) << UInt64(d)
    if d == limit:
        return
    used[v] = True
    for i in range(ball.start[v], ball.start[v + 1]):
        var w = Int(ball.adj[i])
        if not used[w]:
            if leaf[w]:
                # A path into a pendant vertex goes no further.
                lengths[w] |= UInt64(1) << UInt64(d + 1)
            else:
                _walk(ball, leaf, w, d + 1, limit, used, lengths)
    used[v] = False


def path_lengths_to(ball: Ball, limit: Int) -> List[UInt64]:
    """Bit d of result[v] is set when a path of length d <= limit goes root -> v."""
    var n = ball.size()
    var leaf = List[Bool](length=n, fill=False)
    for v in range(n):
        leaf[v] = ball.degree(v) == 1 and v != ball.root
    var used = List[Bool](length=n, fill=False)
    var lengths = List[UInt64](length=n, fill=0)
    _walk(ball, leaf, ball.root, 0, limit, used, lengths)
    return lengths^


def node_depths(ball: Ball, lengths: List[UInt64]) -> List[UInt64]:
    """Bit d of result[v] is set when (v, d) is a node of the unfolding."""
    var nodes = List[UInt64](length=ball.size(), fill=0)
    nodes[ball.root] = 1
    for v in range(ball.size()):
        var next = lengths[v] << 1
        nodes[v] |= next
        for i in range(ball.start[v], ball.start[v + 1]):
            nodes[Int(ball.adj[i])] |= next
    return nodes^


def shell_counts(nodes: List[UInt64], radius: Int) -> List[Int]:
    var counts = List[Int](length=radius + 1, fill=0)
    for v in range(len(nodes)):
        for d in range(radius + 1):
            counts[d] += Int((nodes[v] >> UInt64(d)) & 1)
    return counts^


def next_ball(ball: Ball, radius: Int) -> Ball:
    """The ball of this radius in U(G, root), from a ball of radius - 1 in G."""
    var n = ball.size()
    var lengths = path_lengths_to(ball, radius - 1)
    var nodes = node_depths(ball, lengths)

    var index = List[Int](length=(radius + 1) * n, fill=-1)
    var depth = List[Int]()
    for d in range(radius + 1):
        for v in range(n):
            if (nodes[v] >> UInt64(d)) & 1:
                index[d * n + v] = len(depth)
                depth.append(d)

    # Each edge (u, d) - (w, d + 1), d a path length of u, w in N[u].
    var tails = List[Int32]()
    var heads = List[Int32]()
    for u in range(n):
        for d in range(radius):
            if (lengths[u] >> UInt64(d)) & 1:
                var a = Int32(index[d * n + u])
                tails.append(a)
                heads.append(Int32(index[(d + 1) * n + u]))
                for i in range(ball.start[u], ball.start[u + 1]):
                    tails.append(a)
                    heads.append(Int32(index[(d + 1) * n + Int(ball.adj[i])]))

    var size = len(depth)
    var start = List[Int](length=size + 1, fill=0)
    for e in range(len(tails)):
        start[Int(tails[e]) + 1] += 1
        start[Int(heads[e]) + 1] += 1
    for v in range(size):
        start[v + 1] += start[v]
    var fill = start.copy()
    var adj = List[Int32](length=2 * len(tails), fill=0)
    for e in range(len(tails)):
        var a = Int(tails[e])
        var b = Int(heads[e])
        adj[fill[a]] = Int32(b)
        fill[a] += 1
        adj[fill[b]] = Int32(a)
        fill[b] += 1

    # The stay leaf of the new origin is (root, 1).
    var root = index[n + ball.root] if radius >= 1 else 0
    return Ball(start^, adj^, depth^, root)


def finite_side(ball: Ball, w: Int) -> Int:
    """The number of vertices in the components of ball - w that stop short of
    the boundary. Their neighbours are all inside the ball, so they are
    components of the limit graph minus w as well.
    """
    var radius = ball.depth[ball.size() - 1]
    var seen = List[Bool](length=ball.size(), fill=False)
    seen[w] = True
    var total = 0
    for s in range(ball.size()):
        if seen[s]:
            continue
        seen[s] = True
        var queue = List[Int]()
        queue.append(s)
        var reaches = False
        var head = 0
        while head < len(queue):
            var v = queue[head]
            head += 1
            reaches = reaches or ball.depth[v] == radius
            for i in range(ball.start[v], ball.start[v + 1]):
                var u = Int(ball.adj[i])
                if not seen[u]:
                    seen[u] = True
                    queue.append(u)
        if not reaches:
            total += len(queue)
    return total


def component_without(ball: Ball, start: Int, removed: List[Int]) -> Int:
    """The size of the component of `start` once `removed` is deleted, or -1 if
    it reaches the boundary. A size that is not -1 also holds in the limit.
    """
    var radius = ball.depth[ball.size() - 1]
    var seen = List[Bool](length=ball.size(), fill=False)
    for v in removed:
        seen[v] = True
    seen[start] = True
    var queue = List[Int]()
    queue.append(start)
    var head = 0
    while head < len(queue):
        var v = queue[head]
        head += 1
        if ball.depth[v] == radius:
            return -1
        for i in range(ball.start[v], ball.start[v + 1]):
            var u = Int(ball.adj[i])
            if not seen[u]:
                seen[u] = True
                queue.append(u)
    return len(queue)
