"""The figures of docs/other-rules/no-stay.md, each checked before it is drawn.

Run from research/: mojo run -I mojo mojo/draw_no_stay.mojo

Columns are the vertices of the previous graph in colex order, rows are depths,
and arrows are birth arrows (the first letter that differs increases).
"""

from figures.scene import Scene, INK, ORANGE, BLUE, PURPLE, GREEN
from figures.render import save
from figures.layout import row_height
from unfolding.graph import Graph, Unfolding, path_lengths, unfold, unfold_without_stays


comptime DOT = 6.0


struct Named(Copyable, Movable):
    """A graph with the depth word of each node."""

    var g: Graph
    var words: List[List[Int]]
    var column: List[Int]
    var depth: List[Int]
    var alive: List[Bool]
    """False on a dead node, where only lassos end."""

    def __init__(
        out self,
        var g: Graph,
        var words: List[List[Int]],
        var column: List[Int],
        var depth: List[Int],
        var alive: List[Bool] = List[Bool](),
    ):
        if len(alive) == 0:
            alive = List[Bool](length=g.size(), fill=True)
        self.alive = alive^
        self.g = g^
        self.words = words^
        self.column = column^
        self.depth = depth^

    def width(self) -> Int:
        var m = 0
        for c in self.column:
            m = max(m, c)
        return m + 1

    def height(self) -> Int:
        var m = 0
        for d in self.depth:
            m = max(m, d)
        return m + 1

    def born_before(self, a: Int, b: Int) -> Bool:
        for i in range(len(self.words[a])):
            if self.words[a][i] != self.words[b][i]:
                return self.words[a][i] < self.words[b][i]
        return False

    def node(self, column: Int, depth: Int) raises -> Int:
        for i in range(self.g.size()):
            if self.column[i] == column and self.depth[i] == depth:
                return i
        raise Error("no node at column " + String(column) + ", depth " + String(depth))


def point() -> Named:
    return Named(Graph(1), [[0]], [0], [0])


def named(of: Named, u: Unfolding) -> Named:
    var words = List[List[Int]]()
    for i in range(len(u.depth)):
        var w = of.words[u.vertex[i]].copy()
        w.append(u.depth[i])
        words.append(w^)
    return Named(u.graph.copy(), words^, u.vertex.copy(), u.depth.copy(), u.alive.copy())


def step(of: Named, r: Int) -> Named:
    return named(of, unfold_without_stays(of.g, r))


def edge_count(g: Graph) -> Int:
    var total = 0
    for row in g.adj:
        total += len(row)
    return total // 2


def span(n: Named) -> Int:
    var m = 1
    for a in range(n.g.size()):
        for b in n.g.adj[a]:
            m = max(m, abs(n.column[a] - n.column[b]))
    return m


struct Panel(Copyable, Movable):
    var x: List[Float64]
    var y: List[Float64]
    var right: Float64
    var bottom: Float64

    def __init__(out self, n: Named, left: Float64, top: Float64, dx: Float64, least: Float64):
        var dy = max(least, row_height(span(n), dx, DOT + 3))
        self.x = List[Float64]()
        self.y = List[Float64]()
        for i in range(n.g.size()):
            self.x.append(left + dx * Float64(n.column[i]))
            self.y.append(top + dy * Float64(n.depth[i]))
        self.right = left + dx * Float64(n.width() - 1)
        self.bottom = top + dy * Float64(n.height() - 1)


def on(path: List[Int], a: Int, b: Int) -> Bool:
    for k in range(len(path) - 1):
        if (path[k] == a and path[k + 1] == b) or (path[k] == b and path[k + 1] == a):
            return True
    return False


def draw(mut s: Scene, n: Named, p: Panel, orange: List[Int], blue: List[Int], root: Int, leaves: List[Bool]):
    for a in range(n.g.size()):
        for b in n.g.adj[a]:
            if not n.born_before(a, b):
                continue
            var color = INK
            var width = 1.2
            if on(blue, a, b):
                color = BLUE
                width = 2.4
            if on(orange, a, b):
                color = ORANGE
                width = 2.4
            if len(leaves) > 0 and (leaves[a] or leaves[b]):
                color = PURPLE
                width = 2.0
            s.edge(p.x[a], p.y[a], p.x[b], p.y[b], DOT, color, width, 7)
    for i in range(n.g.size()):
        var dead = not n.alive[i]
        s.circle(p.x[i], p.y[i], DOT, PURPLE if dead else INK, 1.3, "", dead)
    if root >= 0:
        s.circle(p.x[root], p.y[root], DOT, ORANGE, 3.5)


def rows(mut s: Scene, x: Float64, p: Panel, n: Named):
    var done = List[Bool](length=n.height(), fill=False)
    for i in range(n.g.size()):
        if not done[n.depth[i]]:
            done[n.depth[i]] = True
            s.text(x, p.y[i] + 4, String(n.depth[i]), 12, INK, "end")


def title(mut s: Scene, p: Panel, left: Float64, words: String):
    s.text((left + p.right) / 2, 26, words, 13)


def nothing() -> List[Int]:
    return List[Int]()


def no_flags() -> List[Bool]:
    return List[Bool]()


def split() raises:
    """U(G, r) is U'(G, r) with one leaf on each node where a path ends."""
    var one = Named(Graph(2), [[0, 0], [0, 1]], [0, 0], [0, 1])
    one.g.add_edge(0, 1)
    var g = step(step(one, 0), 0)
    var full = named(g, unfold(g.g, 0))
    var bare = step(g, 0)
    var lengths = path_lengths(g.g, 0)
    var dist = List[Int](length=g.g.size(), fill=-1)
    for i in range(full.g.size()):
        if dist[full.column[i]] < 0:
            dist[full.column[i]] = full.depth[i]
    var leaves = List[Bool]()
    var count = 0
    for i in range(full.g.size()):
        var odd = (full.depth[i] - dist[full.column[i]]) % 2 == 1
        leaves.append(odd)
        if odd:
            count += 1
            if len(full.g.adj[i]) != 1:
                raise Error("not a leaf")
    var alive = 0
    for row in lengths:
        for d in row:
            alive += Int(d)
    if count != alive or full.g.size() != bare.g.size() + count:
        raise Error("U is not U' plus one leaf per path end")

    var s = Scene()
    var a = Panel(g, 50, 60, 36, 56)
    var b = Panel(bare, a.right + 90, 60, 36, 56)
    var c = Panel(full, b.right + 90, 60, 36, 56)
    title(s, a, 50, "G, " + String(g.g.size()) + " nodes")
    title(s, b, a.right + 90, "U'(G, r), " + String(bare.g.size()) + " nodes")
    title(s, c, b.right + 90, "U(G, r), " + String(full.g.size()) + " nodes")
    draw(s, g, a, nothing(), nothing(), 0, no_flags())
    draw(s, bare, b, nothing(), nothing(), -1, no_flags())
    draw(s, full, c, nothing(), nothing(), -1, leaves)
    rows(s, 28, c, full)
    var below = max(c.bottom, b.bottom) + 36
    var wide = c.right + 40
    s.text(wide / 2, below, "Stays add only the purple edges and their leaves: one on each node where a path ends.", 13)
    s.dead_key(wide / 2 - 90, below + 24)
    save(s, "figures/no-stay/split.svg", Int(wide), Int(below) + 38)


def squares() raises:
    """A path unfolds to a comb, and a comb unfolds to a chain of squares."""
    var n = 5
    var path = Graph(n)
    var words = List[List[Int]]()
    var column = List[Int]()
    var depth = List[Int]()
    for i in range(n):
        words.append([i])
        column.append(i)
        depth.append(i)
        if i > 0:
            path.add_edge(i - 1, i)
    var line = Named(path^, words^, column^, depth^)
    var comb = step(line, 0)
    if comb.g.size() != 2 * n - 1 or edge_count(comb.g) != comb.g.size() - 1:
        raise Error("the unfolding of a path from its end is not a comb")
    var chain = step(comb, 0)
    # the spine of the comb and its teeth
    var spine = List[Int]()
    for i in range(n):
        spine.append(comb.node(i, i))
    var teeth = nothing()
    for i in range(1, n):
        teeth.append(comb.node(i - 1, i + 1))
        if not comb.g.has_edge(spine[i], teeth[i - 1]):
            raise Error("a tooth is missing")

    var s = Scene()
    var a = Panel(line, 50, 60, 34, 52)
    var b = Panel(comb, a.right + 80, 60, 34, 52)
    var c = Panel(chain, b.right + 80, 60, 34, 52)
    title(s, a, 50, "a geodesic from r")
    title(s, b, a.right + 80, "unfolded: a comb")
    title(s, c, b.right + 80, "unfolded again")
    draw(s, line, a, nothing(), nothing(), 0, no_flags())
    draw(s, comb, b, spine, nothing(), 0, no_flags())
    draw(s, chain, c, nothing(), nothing(), -1, no_flags())
    # the squares A_i - A_(i+1) - C_i - B_i
    var found = 0
    for i in range(1, n - 1):
        var here = chain.node(spine[i], i)
        var next = chain.node(spine[i + 1], i + 1)
        var tooth = chain.node(teeth[i - 1], i + 1)
        var back = chain.node(spine[i], i + 2)
        var ring: List[Int] = [here, next, back, tooth, here]
        for k in range(4):
            if not chain.g.has_edge(ring[k], ring[k + 1]):
                raise Error("not a square")
            var u = ring[k]
            var v = ring[k + 1]
            if not chain.born_before(u, v):
                u = ring[k + 1]
                v = ring[k]
            var color = ORANGE if found % 2 == 0 else BLUE
            s.edge(c.x[u], c.y[u], c.x[v], c.y[v], DOT, color, 2.6, 7)
        found += 1
    rows(s, 28, c, chain)
    var below = max(c.bottom, b.bottom) + 36
    var wide = c.right + 40
    s.text(wide / 2, below, "Each tooth becomes a square (orange and blue in turn). From one square to the next: 1 step or 3.", 13)
    s.dead_key(wide / 2 - 90, below + 24)
    save(s, "figures/no-stay/squares.svg", Int(wide), Int(below) + 38)


def paths_to(g: Graph, v: Int, t: Int, mut used: List[Bool], mut walk: List[Int], mut best: List[List[Int]]):
    if v == t:
        var d = len(walk) - 1
        if len(best[d]) == 0:
            best[d] = walk.copy()
        return
    used[v] = True
    for w in g.adj[v]:
        if not used[w]:
            walk.append(w)
            paths_to(g, w, t, used, walk, best)
            _ = walk.pop()
    used[v] = False


def gap() raises:
    """The smallest-step gap: G'5 reaches a node in 2, 4, 8, 10, 12 steps."""
    var one = Named(Graph(2), [[0, 0], [0, 1]], [0, 0], [0, 1])
    one.g.add_edge(0, 1)
    var h = step(step(step(one, 0), 0), 3)
    if h.g.size() != 7:
        raise Error("not the graph of the figure")
    var r = 1
    var u = step(h, r)
    var origin = 0
    var target = u.node(r, 2)
    var used = List[Bool](length=u.g.size(), fill=False)
    var best = List[List[Int]]()
    for _ in range(u.g.size()):
        best.append(List[Int]())
    var walk: List[Int] = [origin]
    paths_to(u.g, origin, target, used, walk, best)
    var seen = List[Int]()
    for d in range(u.g.size()):
        if len(best[d]) > 0:
            seen.append(d)
    var want: List[Int] = [2, 4, 8, 10, 12]
    if len(seen) != len(want):
        raise Error("lengths are not as the figure says")
    for i in range(len(want)):
        if seen[i] != want[i]:
            raise Error("lengths are not as the figure says")

    var s = Scene()
    var a = Panel(h, 50, 60, 40, 56)
    var b = Panel(u, a.right + 90, 60, 44, 56)
    title(s, a, 50, "H = G'4 and its next root")
    title(s, b, a.right + 90, "U'(H, r) = G'5")
    draw(s, h, a, nothing(), nothing(), r, no_flags())
    draw(s, u, b, best[4], best[8], origin, no_flags())
    s.circle(b.x[target], b.y[target], DOT, GREEN, 3.5, "", not u.alive[target])
    rows(s, 28, b, u)
    var below = b.bottom + 36
    var wide = b.right + 40
    s.text(wide / 2, below, "From the origin to the green node: 4 steps (orange), 8 steps (blue), never 6.", 13)
    s.text(wide / 2, below + 20, "Removing the root of H splits it.", 13)
    s.dead_key(wide / 2 - 90, below + 44)
    save(s, "figures/no-stay/gap.svg", Int(wide), Int(below) + 58)


def main() raises:
    split()
    squares()
    gap()
