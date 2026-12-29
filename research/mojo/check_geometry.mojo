"""The checks behind docs/rule/geometry.md.

Run from research/: mojo run -I mojo mojo/check_geometry.mojo

A step is (G, r) with U = U(G, r); e(v) is the distance from r, D(v) the set of
path lengths, C(v) the set of depths of the nodes over v.
"""

from std.math import sqrt

from unfolding.graph import Graph, Unfolding, path_lengths, unfold_from
from unfolding.symmetry import Order, isomorphic, symmetry, vertex_orbits
from unfolding.store import distances


struct Step(Copyable, Movable):
    """One step (G, r), with D and U."""

    var g: Graph
    var r: Int
    var d: List[List[Bool]]
    var u: Graph
    var vertex: List[Int]
    var depth: List[Int]
    var words: List[List[Int]]
    var node: List[List[Int]]
    """The node (v, d) of U at node[v][d], or -1."""

    def __init__(out self, g: Graph, r: Int, words: List[List[Int]]):
        self.g = g.copy()
        self.r = r
        self.d = path_lengths(g, r)
        var u = unfold_from(g, r, self.d)
        self.u = u.graph.copy()
        self.vertex = u.vertex.copy()
        self.depth = u.depth.copy()
        self.words = List[List[Int]]()
        self.node = List[List[Int]]()
        for _ in range(g.size()):
            self.node.append(List[Int](length=g.size() + 1, fill=-1))
        for i in range(len(self.depth)):
            self.node[self.vertex[i]][self.depth[i]] = i
            var w = words[self.vertex[i]].copy()
            w.append(self.depth[i])
            self.words.append(w^)

    def alive(self, v: Int, t: Int) -> Bool:
        return t < self.g.size() and self.d[v][t]


def require(ok: Bool, what: String) raises:
    if not ok:
        raise Error("FAILED: " + what)


def edges(g: Graph) -> Int:
    var total = 0
    for v in range(g.size()):
        total += len(g.adj[v])
    return total // 2


def retraction(s: Step) raises:
    """The map x -> (pi x, e(pi x)) sends each edge of U to an edge or a vertex, and
    fixes the copy."""
    var e = distances(s.g, s.r)
    var image = List[Int]()
    for x in range(s.u.size()):
        image.append(s.node[s.vertex[x]][e[s.vertex[x]]])
    for x in range(s.u.size()):
        require(image[x] >= 0 and image[image[x]] == image[x], "idempotent")
        for y in s.u.adj[x]:
            require(
                image[x] == image[y] or s.u.has_edge(image[x], image[y]),
                "retraction keeps edges",
            )


def pushed_forward(s: Step) raises:
    """Edge ends of U over (a, b) are [a ~ b] (|D(a)| + |D(b)|), a ~ b closed."""
    var n = s.g.size()
    var count = List[Int](length=n * n, fill=0)
    for x in range(s.u.size()):
        for y in s.u.adj[x]:
            count[s.vertex[x] * n + s.vertex[y]] += 1
    var size = List[Int](length=n, fill=0)
    for v in range(n):
        for t in range(n):
            size[v] += 1 if s.d[v][t] else 0
    for a in range(n):
        for b in range(n):
            var want = 0
            if a == b or s.g.has_edge(a, b):
                want = size[a] + size[b]
            require(count[a * n + b] == want, "anticommutator")


def rejected(s: Step) -> Float64:
    """The share of the squared norm of A applied to the fibre indicators
    (normalised) that leaves the space of functions constant on fibres."""
    var n = s.g.size()
    var fibre = List[Int](length=n, fill=0)
    for v in s.vertex:
        fibre[v] += 1
    var total = 0.0
    var kept = 0.0
    for b in range(n):
        # (A 1_b)(x) = the number of neighbours of x over b.
        var sums = List[Float64](length=n, fill=0.0)
        for x in range(s.u.size()):
            var k = 0
            for y in s.u.adj[x]:
                k += 1 if s.vertex[y] == b else 0
            total += Float64(k * k) / Float64(fibre[b])
            sums[s.vertex[x]] += Float64(k)
        for a in range(n):
            kept += sums[a] * sums[a] / Float64(fibre[a] * fibre[b])
    return (total - kept) / total


def top_eigenvalue(g: Graph) -> Float64:
    """Power iteration on A + 3I, which has no eigenvalue of equal size and
    opposite sign."""
    var n = g.size()
    var x = List[Float64](length=n, fill=1.0)
    var value = 0.0
    for _ in range(4000):
        var y = List[Float64](length=n, fill=0.0)
        for v in range(n):
            var s = 3.0 * x[v]
            for w in g.adj[v]:
                s += x[w]
            y[v] = s
        var norm = 0.0
        for a in y:
            norm += a * a
        var old = 0.0
        for a in x:
            old += a * a
        value = sqrt(norm / old)
        for v in range(n):
            x[v] = y[v] / sqrt(norm)
    return value - 3.0


def sections(s: Step) raises -> Int:
    """The number of h with h(v) in C(v), |h(a) - h(b)| = 1 on edges of G, and
    the shallower end of every edge alive. Counted vertex by vertex, keeping
    the heights of the vertices that still have neighbours to come."""
    var n = s.g.size()
    var order: List[Int] = [s.r]
    var placed = List[Int](length=n, fill=-1)
    placed[s.r] = 0
    var head = 0
    while head < len(order):
        for w in s.g.adj[order[head]]:
            if placed[w] < 0:
                placed[w] = len(order)
                order.append(w)
        head += 1
    var last = List[Int](length=n, fill=0)
    for v in range(n):
        last[v] = placed[v]
        for w in s.g.adj[v]:
            last[v] = max(last[v], placed[w])

    var front = List[Int]()
    var keys = List[List[Int]]()
    var counts: List[Int] = [1]
    keys.append(List[Int]())
    for k in range(n):
        var v = order[k]
        var kept = List[Int]()
        var stay = List[Int]()
        for i in range(len(front)):
            if last[front[i]] > k:
                stay.append(i)
                kept.append(front[i])
        if last[v] > k:
            kept.append(v)
        var next = Dict[String, Int]()
        var next_keys = List[List[Int]]()
        var next_counts = List[Int]()
        for j in range(len(keys)):
            for t in range(n + 1):
                if s.node[v][t] < 0:
                    continue
                var ok = True
                for i in range(len(front)):
                    var w = front[i]
                    if s.g.has_edge(v, w):
                        var h = keys[j][i]
                        if abs(h - t) != 1 or not s.alive(v if t < h else w, min(t, h)):
                            ok = False
                            break
                if not ok:
                    continue
                var key = List[Int]()
                for i in stay:
                    key.append(keys[j][i])
                if last[v] > k:
                    key.append(t)
                var text = String("")
                for a in key:
                    text += String(a) + ","
                if text in next:
                    next_counts[next[text]] += counts[j]
                else:
                    next[text] = len(next_keys)
                    next_keys.append(key^)
                    next_counts.append(counts[j])
        require(len(next_keys) < 400000, "too many states")
        front = kept^
        keys = next_keys^
        counts = next_counts^
    var total = 0
    for c in counts:
        require(c < (1 << 60) - total, "count overflows")
        total += c
    return total


def reversal(s: Step) -> Tuple[Int, Int]:
    """The most edges (u, d) - (w, d+1) that d -> c - d sends to edges, over c."""
    var best = 0
    var at = 0
    var n = s.g.size()
    for c in range(1, 2 * n + 2):
        var kept = 0
        for x in range(s.u.size()):
            for y in s.u.adj[x]:
                if s.depth[y] != s.depth[x] + 1:
                    continue
                var a = c - s.depth[x]
                var b = c - s.depth[y]
                if a < 0 or b < 0 or a > n or b > n:
                    continue
                var p = s.node[s.vertex[x]][a]
                var q = s.node[s.vertex[y]][b]
                if p >= 0 and q >= 0 and s.u.has_edge(p, q):
                    kept += 1
        if kept > best:
            best = kept
            at = c
    return (best, at)


def detour_jumps(s: Step) -> Int:
    """The largest |l(a) - l(b)| over edges of G, with l = max D."""
    var n = s.g.size()
    var top = List[Int](length=n, fill=0)
    for v in range(n):
        for t in range(n):
            if s.d[v][t]:
                top[v] = t
    var jump = 0
    for a in range(n):
        for b in s.g.adj[a]:
            jump = max(jump, abs(top[a] - top[b]))
    return jump


def metric(s: Step) raises:
    """Distances in U against max over letters of |x_i - y_i|, and against the
    distance in G-with-loops times a path."""
    var n = s.u.size()
    var base = List[List[Int]]()
    for v in range(s.g.size()):
        base.append(distances(s.g, v))
    var pairs = 0
    var letters = 0
    var product = 0
    var worst = 0
    for x in range(n):
        var far = distances(s.u, x)
        for y in range(x + 1, n):
            var cheb = 0
            for i in range(len(s.words[x])):
                cheb = max(cheb, abs(s.words[x][i] - s.words[y][i]))
            var dd = abs(s.depth[x] - s.depth[y])
            var low = max(base[s.vertex[x]][s.vertex[y]], dd)
            if (low - dd) % 2 != 0:
                low += 1
            require(far[y] >= low and far[y] >= cheb, "distance bound")
            pairs += 1
            letters += 1 if far[y] == cheb else 0
            product += 1 if far[y] == low else 0
            worst = max(worst, far[y] - low)
    print(
        "    pairs", pairs, "| distance = largest letter gap", letters,
        "| = product distance", product, "| largest excess over product", worst,
    )


def autos(g: Graph, origin: Int) raises:
    var free = symmetry(g, List[Int](length=g.size(), fill=0)).order()
    var colours = List[Int](length=g.size(), fill=0)
    colours[origin] = 1
    var fixed = symmetry(g, colours).order()
    var reps = vertex_orbits(g)
    print(
        "    nodes", g.size(), "| orbits", len(reps), "| log2 |Aut|", free.log2_floor(),
        "| log2 |Aut fixing origin|", fixed.log2_floor(),
        "| every automorphism fixes the origin", free.equals(fixed),
    )


def bridge_at(g: Graph, r: Int) -> Bool:
    """Whether some edge at r is a bridge."""
    for w in g.adj[r]:
        var seen = List[Bool](length=g.size(), fill=False)
        seen[w] = True
        var queue: List[Int] = [w]
        var head = 0
        var other = False
        while head < len(queue):
            var v = queue[head]
            head += 1
            for x in g.adj[v]:
                if x == r and v != w:
                    other = True
                if x != r and not seen[x]:
                    seen[x] = True
                    queue.append(x)
        if not other:
            return True
    return False


def quotient_eigenvalue(s: Step) -> Float64:
    """The top eigenvalue of A of U restricted to functions constant on fibres."""
    var n = s.g.size()
    var fibre = List[Int](length=n, fill=0)
    for v in s.vertex:
        fibre[v] += 1
    var x = List[Float64](length=n, fill=1.0)
    var value = 0.0
    for _ in range(4000):
        var y = List[Float64](length=n, fill=0.0)
        for v in range(n):
            y[v] = 3.0 * x[v]
        for p in range(s.u.size()):
            for q in s.u.adj[p]:
                var a = s.vertex[p]
                var b = s.vertex[q]
                y[a] += x[b] / sqrt(Float64(fibre[a] * fibre[b]))
        var norm = 0.0
        var old = 0.0
        for v in range(n):
            norm += y[v] * y[v]
            old += x[v] * x[v]
        value = sqrt(norm / old)
        for v in range(n):
            x[v] = y[v] / sqrt(norm)
    return value - 3.0


def main() raises:
    print("every history to G5: the step from each (G, r), up to symmetry")
    var graphs: List[Graph] = [Graph(1)]
    var steps = 0
    var bridged = 0
    var two = 0
    var moved = 0
    for k in range(1, 6):
        var next = List[Graph]()
        for i in range(len(graphs)):
            var g = graphs[i].copy()
            for r in vertex_orbits(g):
                var words = List[List[Int]]()
                for _ in range(g.size()):
                    words.append(List[Int]())
                var s = Step(g, r, words)
                retraction(s)
                pushed_forward(s)
                steps += 1
                var flat = sections(s)
                require(flat >= 2 or g.size() == 1, "two sections at least")
                two += 1 if flat == 2 else 0
                if bridge_at(g, r):
                    require(flat == 2, "a bridge at the root gives two sections")
                    bridged += 1
                var origin = s.node[r][0]
                var colours = List[Int](length=s.u.size(), fill=0)
                var whole = symmetry(s.u, colours).order()
                colours[origin] = 1
                if not whole.equals(symmetry(s.u, colours).order()):
                    moved += 1
                if k < 5:
                    var known = False
                    for h in next:
                        if isomorphic(h, s.u):
                            known = True
                            break
                    if not known:
                        next.append(s.u.copy())
        print("  G" + String(k + 1), "distinct", len(next) if k < 5 else -1)
        graphs = next^
    print("  steps", steps, "| retraction and anticommutator hold")
    print("  two sections", two, "| bridge at the root", bridged)
    print("  steps where an automorphism of U moves the origin", moved)

    for second in range(2):
        print("history", "0^w" if second == 0 else "01^w")
        var g = Graph(1)
        var words: List[List[Int]] = [[0]]
        var r = 0
        for k in range(1, 6):
            var s = Step(g, r, words)
            retraction(s)
            pushed_forward(s)
            print("  G" + String(k) + " -> G" + String(k + 1))
            var v = reversal(s)
            print(
                "    nodes", s.u.size(), "| rejected share", rejected(s),
                "| top eigenvalue", top_eigenvalue(g), "->", top_eigenvalue(s.u),
            )
            print("    top eigenvalue of the fibre-constant part", quotient_eigenvalue(s))
            print(
                "    detour jump on an edge", detour_jumps(s),
                "| depth reversal keeps", v[0], "of", edges(s.u), "edges at c =", v[1],
            )
            print("    sections", sections(s))
            metric(s)
            # The next root: the old root with letter `second`.
            var next_r = s.node[r][second] if k > 1 or second == 0 else s.node[r][0]
            var origin = s.node[s.r][0]
            autos(s.u, origin)
            g = s.u.copy()
            words = s.words.copy()
            r = next_r if next_r >= 0 else origin
