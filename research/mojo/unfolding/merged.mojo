"""The total unfolding cut off at a time instead of a label length: every label
whose last entry is at most T, and every edge between two of them.

A label is kept as a mask, bit t set when t is in the list, so there are at most
2^T of them. A path that could leave the cut graph would have to be too long to
matter (its time grows by at most one a step), so each cut graph is unfolded
exactly.
"""

from unfolding.sample import Ball, unfold_ball


struct Merged(Movable):
    var near: List[List[Int]]
    """`near[mask]`: the labels joined to it, empty when `mask` is no label."""
    var labels: Int
    var edges: Int
    var graphs: Int
    """The distinct labelled graphs that were unfolded."""

    def __init__(out self, T: Int):
        self.near = List[List[Int]](length=1 << (T + 1), fill=List[Int]())
        self.labels = 1
        self.edges = 0
        self.graphs = 0


def mask(label: List[Int]) -> Int:
    var out = 0
    for t in label:
        out |= 1 << t
    return out


def _time(var m: Int) -> Int:
    var t = 0
    while m > 1:
        m >>= 1
        t += 1
    return t


def _link(mut out: Merged, a: Int, b: Int):
    if b in out.near[a]:
        return
    if not out.near[a] and a:
        out.labels += 1
    if not out.near[b] and b:
        out.labels += 1
    out.near[a].append(b)
    out.near[b].append(a)
    out.edges += 1


def _build(g: Ball, masks: List[Int], T: Int, mut out: Merged, mut done: Dict[Int, Bool]) raises:
    for u in range(len(g.adj)):
        var start = _time(masks[u]) + 1
        if start > T:
            continue
        var up = unfold_ball(g, u, T - start)
        var next = List[Int]()
        for x in range(len(up.adj)):
            next.append(masks[up.vertex[x]] | (1 << (start + up.depth[x])))
        _link(out, masks[u], next[0])
        # a graph is its set of labelled edges: two hashes of the set, so that
        # one history's graph met again is not unfolded again
        var sum = UInt64(len(next))
        var mix: UInt64 = 0
        for x in range(len(up.adj)):
            for y in up.adj[x]:
                if x < y:
                    var h = (UInt64(next[x]) * 0x9E3779B97F4A7C15) ^ (UInt64(next[y]) * 0xC2B2AE3D27D4EB4F)
                    h = (h ^ (h >> 29)) * 0xBF58476D1CE4E5B9
                    h = h ^ (h >> 32)
                    sum += h
                    mix ^= h * 0x94D049BB133111EB
        var key = Int(sum ^ (mix << 1))
        if key not in done:
            done[key] = True
            for x in range(len(up.adj)):
                for y in up.adj[x]:
                    if x < y:
                        _link(out, next[x], next[y])
            _build(up, next, T, out, done)


def merged_to(T: Int) raises -> Merged:
    var out = Merged(T)
    var done = Dict[Int, Bool]()
    _build(Ball(), [0], T, out, done)
    out.graphs = len(done)
    return out^


def distance(g: Merged, a: Int, b: Int) -> Int:
    """The fewest edges from a to b, by search from both ends."""
    if a == b:
        return 0
    var seen_a = Dict[Int, Bool]()
    var seen_b = Dict[Int, Bool]()
    var edge_a: List[Int] = [a]
    var edge_b: List[Int] = [b]
    seen_a[a] = True
    seen_b[b] = True
    var far = 0
    while len(edge_a) and len(edge_b):
        far += 1
        var first = len(edge_a) <= len(edge_b)
        var front = edge_a.copy() if first else edge_b.copy()
        var next = List[Int]()
        for x in front:
            for y in g.near[x]:
                if (y in seen_b) if first else (y in seen_a):
                    return far
                if first and y not in seen_a:
                    seen_a[y] = True
                    next.append(y)
                elif not first and y not in seen_b:
                    seen_b[y] = True
                    next.append(y)
        if first:
            edge_a = next^
        else:
            edge_b = next^
    return -1
