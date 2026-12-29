"""Draws the figures of the other notes: the limit graph, gaps, growth, variants.

Run from research/:

    mojo run -I mojo mojo/draw_notes.mojo

`mojo run tasks.mojo figures` runs this with the two other figure programs. What can be
computed is computed, and checked on the way; the schematics are laid out by hand.
"""

from figures.scene import Scene, NODE, num, INK, ORANGE, BLUE, PURPLE, GREEN
from figures.render import save
from unfolding.history import Step, history, limit_ball
from unfolding.graph import Graph, unfold, path_lengths
from unfolding.limit import one_vertex, next_ball, path_lengths_to, node_depths, Ball


def f(x: Int) -> Float64:
    return Float64(x)


def left(mut s: Scene, x: Float64, y: Float64, words: String, color: String = INK, size: Int = 13, bold: Bool = False):
    s.text(x, y, words, size, color, "start", bold)


def listed(bits: UInt64) -> String:
    var out = String("")
    for d in range(64):
        if (bits >> UInt64(d)) & 1:
            out += ("," if out != "" else "") + String(d)
    return out


def box(mut s: Scene, x: Float64, y: Float64, w: Float64, h: Float64, color: String):
    s.path("M" + num(x) + " " + num(y) + "h" + num(w) + "v" + num(h) + "h" + num(-w) + "z", color, 1.4)


# The limit graph of 01^w (docs/growth/limit.md).


def limit_to(radius: Int) -> Ball:
    var ball = one_vertex()
    for r in range(1, radius + 1):
        ball = next_ball(ball, r)
    return next_ball(ball, radius)


def delays() raises:
    var known = [1, 2, 3, 5, 9, 15, 27, 55, 108, 210, 421, 841, 1683, 3365]
    # A node of the ball of radius 13 lies over a vertex of the ball before it.
    var before = limit_to(12)
    var nodes = node_depths(before, path_lengths_to(before, 12))
    var seen = List[Int](length=14 * 14, fill=0)
    var total = List[Int](length=14, fill=0)
    for v in range(before.size()):
        var t = 0 if v == before.root else before.depth[v] + 1
        for n in range(14):
            if (nodes[v] >> UInt64(n)) & 1:
                seen[n * 14 + n - t] += 1
                total[n] += 1
    for n in range(14):
        if total[n] != known[n]:
            raise Error("a(" + String(n) + ") is not as recorded")

    var s = Scene()
    var cw = 62.0
    var ch = 30.0
    s.text(360, 18, "Nodes at depth n of the limit graph, split by delay δ = n − t")
    for d in range(9):
        s.text(70 + cw * f(d), 45, "δ=" + String(d))
    s.text(70 + cw * 9, 45, "total")
    for n in range(14):
        var y = 70 + ch * f(n)
        s.text(20, y + 4, String(n))
        for d in range(9):
            if d > n or seen[n * 14 + d] == 0:
                continue
            var x = 70 + cw * f(d)
            var k = n - 1 - d
            var full = k >= 0 and seen[n * 14 + d] == (known[k] if k != 1 else 1)
            var color = String(ORANGE)
            if full:
                color = BLUE if n - d >= 5 and d <= n - d - 5 else GREEN
            if k < 0:
                color = INK
            box(s, x - 28, y - 12, 56, 24, color)
            s.text(x, y + 4, String(seen[n * 14 + d]))
        s.text(70 + cw * 9, y + 4, String(total[n]))
    var y = 70 + ch * 14 + 10
    var key = [String(BLUE), GREEN, ORANGE, INK]
    var words: List[String] = ["proved equal to a(n−1−δ)", "equal, seen only", "fewer", "start-up"]
    var at: List[Float64] = [20.0, 240.0, 400.0, 500.0]
    for i in range(4):
        box(s, at[i], y - 11, 18, 13, key[i])
        left(s, at[i] + 26, y, words[i])
    save(s, "figures/limit/delays.svg", 660, Int(y) + 16)


def seed() raises:
    var ball = limit_to(7)
    var lengths = path_lengths_to(ball, 7)
    var n = ball.size()
    var dist = List[Int](length=n, fill=99)
    for v in range(n):
        for d in range(8):
            if (lengths[v] >> UInt64(d)) & 1:
                dist[v] = d
                break
    var gate = -1
    for v in range(n):
        if dist[v] == 4 and ball.degree(v) == 8:
            gate = v
            break
    if gate < 0:
        raise Error("no gateway")
    # The finite side: what the next root reaches without passing the gateway.
    var side = List[Bool](length=n, fill=False)
    side[ball.root] = True
    side[gate] = True
    var stack: List[Int] = [ball.root]
    while len(stack) > 0:
        var v = stack.pop()
        for i in range(ball.start[v], ball.start[v + 1]):
            var w = Int(ball.adj[i])
            if not side[w]:
                side[w] = True
                stack.append(w)
    for i in range(ball.start[gate], ball.start[gate + 1]):
        var w = Int(ball.adj[i])
        if ball.degree(w) == 1:
            side[w] = True
    var count = 0
    for v in range(n):
        count += Int(side[v])
    if count != 15:
        raise Error("the finite side should have 15 vertices")

    # One row for each distance, each row ordered by where its neighbours above are.
    var x = List[Float64](length=n, fill=0.0)
    var placed = List[Bool](length=n, fill=False)
    for t in range(8):
        var row = List[Int]()
        var keys = List[Float64]()
        for v in range(n):
            if side[v] and dist[v] == t:
                var total = 0.0
                var above = 0
                for i in range(ball.start[v], ball.start[v + 1]):
                    var u = Int(ball.adj[i])
                    if placed[u]:
                        total += x[u]
                        above += 1
                var key = total / f(max(1, above))
                var at = 0
                while at < len(row) and keys[at] <= key:
                    at += 1
                row.insert(at, v)
                keys.insert(at, key)
        for k in range(len(row)):
            x[row[k]] = 380 + (f(k) - f(len(row) - 1) / 2) * 110
            placed[row[k]] = True

    var s = Scene()
    s.text(30, 20, "t")
    var deepest = 0
    for v in range(n):
        if side[v]:
            deepest = max(deepest, dist[v])
    for t in range(deepest + 1):
        s.text(30, 44 + 80 * f(t), String(t))
    # Birth arrows need the depth words. The ball with words numbers its nodes
    # in the same order, which is checked edge by edge.
    var origin = 0
    var words = limit_ball(7, origin)
    if words.size() != n or origin != ball.root:
        raise Error("the two balls differ")
    for e in range(len(words.tail)):
        var a = words.tail[e]
        var b = words.head[e]
        var there = False
        for i in range(ball.start[a], ball.start[a + 1]):
            there = there or Int(ball.adj[i]) == b
        if not there:
            raise Error("the two balls differ in an edge")
        if side[a] and side[b]:
            s.edge(x[a], 40 + 80 * f(dist[a]), x[b], 40 + 80 * f(dist[b]), 6, INK, 1.2, 7)
    for v in range(n):
        if side[v]:
            var color = String(PURPLE) if v == gate else String(INK)
            var y = 40 + 80 * f(dist[v])
            s.circle(x[v], y, 6, color, 2.5 if v == gate else 1.4, "", not words.alive[v])
            left(s, x[v] + 11, y + 4, listed(lengths[v]), color)
    var gx = x[gate]
    var gy = 40 + 80 * f(dist[gate])
    for k in range(5):
        s.edge(gx, gy, gx - 120 + 60 * f(k), gy + 120, 6, BLUE, 1.2, 7)
    s.text(gx, gy + 140, "everything else (infinite)", 13, BLUE)
    s.text(gx - 14, gy + 4, "gateway", 13, PURPLE, "end")
    s.text(380, 560, "Labels: all path lengths from the next root (t = 0). Arrows are birth arrows.")
    s.dead_key(170, 582, "dashed: dead, no path from the origin ends there at its depth")
    save(s, "figures/limit/seed.svg", 780, 596)


def detour() raises:
    var s = Scene()

    def x(i: Float64) -> Float64:
        return 110 + 105 * i

    def y(d: Int) -> Float64:
        return 140 + 70 * f(d)

    left(s, 20, 18, "In X: a path, with a free neighbour y at x1 and at x3. Arrows: the way the path is walked.")
    for i in range(5):
        s.circle(x(f(i)), 50, 5, INK, 1.4)
        s.text(x(f(i)), 82, "x" + String(i))
        if i < 4:
            s.edge(x(f(i)), 50, x(f(i + 1)), 50, 6)
    for i in [1, 3]:
        s.circle(x(f(i)) + 45, 28, 5, INK, 1.4)
        s.edge(x(f(i)), 50, x(f(i)) + 45, 28, 6, BLUE)
        left(s, x(f(i)) + 58, 32, "y", BLUE)
    left(s, 20, 105, "In U(X): the same path takes two extra steps at each")
    for d in range(6):
        s.text(40, y(d) + 4, String(d))
    var names: List[String] = ["x0", "x1", "y", "x1", "x2", "x3", "y", "x3", "x4"]
    var column: List[Float64] = [0.0, 1.0, 1.45, 1.0, 2.0, 3.0, 3.45, 3.0, 4.0]
    var depth = [0, 1, 2, 3, 2, 3, 4, 5, 4]
    for k in range(8):
        var extra = k == 1 or k == 2 or k == 5 or k == 6
        s.edge(x(column[k]), y(depth[k]), x(column[k + 1]), y(depth[k + 1]), 7, BLUE if extra else ORANGE, 1.8)
    # X: the path x0..x4 with a pendant at x1 (vertex 5) and at x3 (vertex 6).
    var graph = Graph(7)
    for i in range(4):
        graph.add_edge(i, i + 1)
    graph.add_edge(1, 5)
    graph.add_edge(3, 6)
    var lifted = unfold(graph, 0)
    var vertex = [0, 1, 5, 1, 2, 3, 6, 3, 4]
    var dead = 0
    for k in range(9):
        var found = False
        for i in range(lifted.graph.size()):
            if lifted.vertex[i] == vertex[k] and lifted.depth[i] == depth[k]:
                found = True
                dead += Int(not lifted.alive[i])
                s.circle(x(column[k]), y(depth[k]), 6, INK, 1.4, "", not lifted.alive[i])
        if not found:
            raise Error("a node of the detour is missing")
        s.text(x(column[k]) - 11, y(depth[k]) + 4, "(" + names[k] + "," + String(depth[k]) + ")", 12, INK, "end")
    s.text(300, y(5) + 50, "Length 4 + 2·2 = 8, ending at (x4, 4).")
    s.dead_key(200, y(5) + 74)
    if dead != 2:
        raise Error("two nodes of the detour should be dead")
    save(s, "figures/limit/detour.svg", 600, Int(y(5)) + 88)


# Gaps (docs/paths/gaps.md): an edge whose shortest way round is not three steps.


def simple_paths(g: Graph, v: Int, to: Int, length: Int, mut used: List[Bool]) -> Int:
    if length == 0:
        return Int(v == to)
    used[v] = True
    var total = 0
    for w in g.adj[v]:
        if not used[w]:
            total += simple_paths(g, w, to, length - 1, used)
    used[v] = False
    return total


def domino() raises:
    var g = Graph(6)
    var ends = [0, 1, 1, 2, 0, 3, 1, 4, 2, 5, 3, 4, 4, 5]
    for e in range(7):
        g.add_edge(ends[2 * e], ends[2 * e + 1])
    var u = unfold(g, 1)

    def find(vertex: Int, depth: Int) raises {imm u} -> Int:
        for i in range(u.graph.size()):
            if u.vertex[i] == vertex and u.depth[i] == depth:
                return i
        raise Error("no such node")

    # From s to t the long way.
    var walk = [3, 4, 4, 3, 5, 4, 2, 5, 1, 6, 0, 5]
    var path = List[Int]()
    for k in range(6):
        path.append(find(walk[2 * k], walk[2 * k + 1]))
    for k in range(5):
        if not u.graph.has_edge(path[k], path[k + 1]):
            raise Error("the blue path is not there")
    var from_s = path[0]
    var to_t = path[5]
    var used = List[Bool](length=u.graph.size(), fill=False)
    if not u.graph.has_edge(from_s, to_t) or simple_paths(u.graph, from_s, to_t, 3, used) != 0:
        raise Error("s and t are not as the figure says")

    var s = Scene()

    def x(i: Int) {imm u} -> Float64:
        return 318 + 72 * f(u.vertex[i])

    def y(i: Int) {imm u} -> Float64:
        return 82 + 56 * f(u.depth[i])

    var gx: List[Float64] = [38.0, 108.0, 178.0, 38.0, 108.0, 178.0]
    var gy: List[Float64] = [222.0, 222.0, 222.0, 292.0, 292.0, 292.0]
    for e in range(7):
        var a = ends[2 * e]
        var b = ends[2 * e + 1]
        s.edge(gx[a], gy[a], gx[b], gy[b], NODE, INK, 1.4, 0)
    for v in range(6):
        s.circle(gx[v], gy[v], NODE, INK, 1.4)
        s.label(gx[v], gy[v], String(v))
    s.circle(gx[1], gy[1], NODE, ORANGE, 3.5)
    s.text(108, 182, "G: the domino, root 1")
    s.text(108, 337, "gap-free from every root")
    s.edge(225, 257, 248, 257, 0, INK, 1.4, 8)

    s.text(278, 52, "vertex", 12)
    for v in range(6):
        s.text(318 + 72 * f(v), 52, String(v), 14)
    for d in range(7):
        s.text(278, 86 + 56 * f(d), String(d), 12)
    s.text(278, 448, "depth", 12)
    for a in range(u.graph.size()):
        for b in u.graph.adj[a]:
            if u.depth[b] == u.depth[a] + 1:
                s.edge(x(a), y(a), x(b), y(b), 9, INK, 1, 0, "", 0.45)
    for i in range(u.graph.size()):
        s.circle(x(i), y(i), 9, INK, 1.2, "", not u.alive[i])
    for k in range(5):
        s.edge(x(path[k]), y(path[k]), x(path[k + 1]), y(path[k + 1]), 9, BLUE, 2.4, 0)
        s.circle(x(path[k]), y(path[k]), 9, BLUE, 2.4, "", not u.alive[path[k]])
    s.edge(x(from_s), y(from_s), x(to_t), y(to_t), 9, ORANGE, 3, 0)
    s.circle(x(from_s), y(from_s), 9, ORANGE, 2.4, "", not u.alive[from_s])
    s.circle(x(to_t), y(to_t), 9, ORANGE, 2.4, "", not u.alive[to_t])
    s.circle(x(0), y(0), 9, ORANGE, 3.5)
    s.text(x(from_s) - 11, y(from_s) - 16, "s", 16, ORANGE, "middle", True)
    s.text(x(to_t) - 19, y(to_t) + 4, "t", 16, ORANGE, "middle", True)
    s.text(408, 477, "U(G, 1): from s to t, one step (orange) or five (blue), never three", 14)
    s.text(408, 497, "No arrows: the lengths of paths ignore them.", 12)
    s.dead_key(300, 520, "dead: only lassos end there", 12)
    save(s, "figures/gap/domino.svg", 720, 534)


def g6_gap() raises:
    var roots: List[String] = ["0", "00", "000", "0000", "00000"]
    var h = history(roots)
    ref g5 = h[4]
    ref g6 = h[5]
    var columns: List[String] = ["01222", "01233", "01224", "01234", "01135", "01235", "01236"]
    var vertex = List[Int]()
    for name in columns:
        vertex.append(g5.find(name))

    def node(column: Int, depth: Int) raises {imm g6, imm vertex} -> Int:
        for i in range(g6.size()):
            if g6.column[i] == vertex[column] and g6.depth[i] == depth:
                return i
        raise Error("no node at depth " + String(depth))

    # b, seven steps round, t.
    var way = [1, 23, 0, 22, 1, 21, 2, 20, 5, 21, 6, 22, 5, 23, 2, 24]
    var path = List[Int]()
    for k in range(8):
        path.append(node(way[2 * k], way[2 * k + 1]))
    var b = path[0]
    var t = path[7]

    def joined(u: Int, v: Int) {imm g6} -> Bool:
        for e in range(len(g6.tail)):
            if (g6.tail[e] == u and g6.head[e] == v) or (g6.tail[e] == v and g6.head[e] == u):
                return True
        return False

    for k in range(7):
        if not joined(path[k], path[k + 1]):
            raise Error("the blue path is not there")
    if not joined(b, t):
        raise Error("b and t are not joined")

    var s = Scene()

    def x(i: Int) {imm g6, imm vertex} -> Float64:
        for c in range(len(vertex)):
            if vertex[c] == g6.column[i]:
                return 135 + 110 * f(c)
        return -100.0

    def y(i: Int) {imm g6} -> Float64:
        return 78 + 78 * f(g6.depth[i] - 20)

    left(s, 20, 28, "vertex of G5")
    for c in range(7):
        s.text(135 + 110 * f(c), 28, columns[c], 14)
    for d in range(5):
        left(s, 22, 82 + 78 * f(d), "depth " + String(20 + d), INK, 12)

    var others = List[Int]()
    for e in range(len(g6.tail)):
        var u = g6.tail[e]
        var v = g6.head[e]
        if u != b and u != t and v != b and v != t:
            continue
        var other = v if (u == b or u == t) else u
        if other == path[1] or other == path[6] or (u == b and v == t) or (u == t and v == b):
            continue
        if x(other) < 0:
            raise Error("an edge at b or t leaves the columns drawn")
        var tail = g6.tail[e]
        var head = g6.head[e]
        s.edge(x(tail), y(tail), x(head), y(head), 9, INK, 1.2, 7, "4 4", 0.7)
        others.append(other)
    for i in others:
        s.circle(x(i), y(i), 9, INK, 1.2, "", not g6.alive[i])
    def born_first(u: Int, v: Int) {imm g6} -> Bool:
        for e in range(len(g6.tail)):
            if g6.tail[e] == u and g6.head[e] == v:
                return True
        return False

    for k in range(7):
        var u = path[k]
        var v = path[k + 1]
        if born_first(u, v):
            s.edge(x(u), y(u), x(v), y(v), 9, BLUE, 2.6, 9)
        else:
            s.edge(x(v), y(v), x(u), y(u), 9, BLUE, 2.6, 9)
        s.text((x(u) + x(v)) / 2 + 9, (y(u) + y(v)) / 2 - 5, String(k + 1), 13, BLUE)
    for i in path:
        s.circle(x(i), y(i), 9, BLUE, 2.4, "", not g6.alive[i])
    if born_first(b, t):
        s.edge(x(b), y(b), x(t), y(t), 9, ORANGE, 3.2, 10)
    else:
        s.edge(x(t), y(t), x(b), y(b), 9, ORANGE, 3.2, 10)
    s.circle(x(b), y(b), 9, ORANGE, 2.6, "", not g6.alive[b])
    s.circle(x(t), y(t), 9, ORANGE, 2.6, "", not g6.alive[t])
    s.text(x(b) - 20, y(b) + 5, "b", 16, ORANGE, "middle", True)
    s.text(x(t) + 18, y(t) + 5, "t", 16, ORANGE, "middle", True)
    s.text(460, 458, "b to t: 1 step (orange) or 7 (blue). Dashed: every other edge at b or t.", 14)
    s.text(460, 480, "None starts a path across of length 3 or 5 (checked in Lean). Arrows are birth arrows; numbers give the order of travel.", 14)
    s.dead_key(350, 504, "dashed node: dead, only lassos end there", 14)
    save(s, "figures/gap/g6-gap.svg", 920, 520)


# Theorem D (docs/growth/rooted-growth.md): schematics on lattices.


def grid(mut s: Scene, x0: Float64, y0: Float64, dx: Float64, dy: Float64, wide: Int, tall: Int, r: Float64):
    """The lattice with nodes where i + j is even, joined diagonally.

    Every edge has one end of each parity of i, so each is drawn once, from its
    left end.
    """
    for i in range(wide):
        for j in range(tall):
            if (i + j) % 2 != 0:
                continue
            var x = x0 + dx * f(i)
            var y = y0 + dy * f(j)
            s.circle(x, y, r, INK, 1)
            for side in [-1, 1]:
                for step in [-1, 1]:
                    var ii = i + side
                    var jj = j + step
                    if ii >= 0 and ii < wide and jj >= 0 and jj < tall:
                        s.edge(x, y, x0 + dx * f(ii), y0 + dy * f(jj), r, INK, 1, 0, "", 0.45)


def fat_path() raises:
    var s = Scene()
    var names: List[String] = ["q₀", "q₁", "q₂", "q₃", "q₄", "q₅"]
    for i in range(6):
        var x = 40 + 42 * f(i)
        s.circle(x, 120, 7, ORANGE, 1.8)
        s.text(x, 148, names[i], 14, ORANGE)
        if i < 5:
            s.edge(x, 120, x + 42, 120, 7, ORANGE, 2, 0)
    s.text(145, 90, "a path in G", 14)
    s.text(145, 184, "each q has paths from the root", 14)
    s.text(145, 202, "of all lengths a … a+H−1", 14)
    s.text(145, 220, "(of its own parity)", 14)
    var rows: List[String] = ["a", "a+1", "a+2", "a+3", "a+4"]
    for i in range(6):
        s.text(330 + 46 * f(i), 25, names[i], 14, ORANGE)
    grid(s, 330, 50, 46, 34, 6, 5, 7)
    for j in range(5):
        left(s, 600, 55 + 34 * f(j), rows[j], INK, 14)
    s.text(445, 215, "L(5, 4) inside U(G, r): column = i, row = depth", 14)
    s.text(325, 236, "Schematic: no birth order, so no arrows; nothing is marked dead.", 12)
    save(s, "figures/growth/fat-path.svg", 650, 250)


def path_through(mut s: Scene, points: List[Int], color: String, width: Float64, stretch: Float64 = 1.0):
    """A polyline through (x, y) pairs."""
    var d = String("M")
    for k in range(len(points) // 2):
        # Stretched about the lattice's corner, (30, 60).
        var x = 30 + stretch * f(points[2 * k] - 30)
        var y = 60 + stretch * f(points[2 * k + 1] - 60)
        d += ("L" if k > 0 else "") + num(x) + " " + num(y)
    s.path(d, color, width)


def teeth() raises:
    var s = Scene()
    grid(s, 30, 40, 30, 30, 13, 8, 4)
    path_through(s, [30, 40, 60, 70, 30, 100, 60, 130, 30, 160, 60, 190, 30, 220, 60, 250, 90, 220, 120, 190,
        90, 160, 120, 130, 90, 100, 120, 70, 150, 40, 180, 70, 150, 100, 180, 130, 210, 100, 240, 70,
        270, 40, 300, 70, 270, 100, 300, 130, 270, 160, 300, 190, 330, 160, 360, 130, 330, 100, 360, 70, 390, 40], ORANGE, 3)
    s.circle(30, 40, 7, ORANGE, 2.5)
    s.circle(390, 40, 7, ORANGE, 2.5)
    s.text(90, 22, "t = 6", 14, ORANGE)
    s.text(210, 22, "t = 2", 14, ORANGE)
    s.text(330, 22, "t = 4", 14, ORANGE)
    s.text(210, 278, "length 30; changing one depth by 1 changes the length by 2", 14)
    s.text(210, 298, "A lattice with no root: no arrows, no dead nodes.", 12)
    save(s, "figures/growth/teeth.svg", 420, 310)


def squaring() raises:
    var s = Scene()
    var k = 22.0 / 14.0

    def x(v: Int) {imm k} -> Float64:
        return 30 + k * f(v - 30)

    def y(v: Int) {imm k} -> Float64:
        return 60 + k * f(v - 60)

    grid(s, 30, 60, 22, 22, 35, 17, 2.5)
    path_through(s, [128, 130, 142, 144, 128, 158, 142, 172, 128, 186, 142, 200, 156, 214, 170, 200, 156, 186,
        170, 172, 156, 158, 170, 144, 184, 130, 198, 144, 184, 158, 198, 172, 212, 186, 226, 172, 212, 158,
        226, 144, 240, 130], ORANGE, 3, k)
    path_through(s, [240, 130, 254, 144, 268, 158, 282, 172, 296, 186, 310, 200, 324, 186, 338, 200, 352, 186,
        366, 200, 380, 186, 394, 200, 408, 186], BLUE, 3, k)
    path_through(s, [352, 130, 366, 144, 352, 158, 366, 172, 352, 186, 366, 200, 352, 214, 366, 228, 380, 242,
        394, 228, 380, 214, 394, 200, 380, 186, 394, 172, 380, 158, 394, 144, 408, 130, 422, 144, 408, 158,
        422, 172, 408, 186, 422, 200, 408, 214, 422, 228, 436, 242, 450, 228, 436, 214, 450, 200, 436, 186,
        450, 172, 436, 158, 450, 144, 464, 130], PURPLE, 2, k)
    s.line(x(128) - 50, y(130) - 95, x(128), y(130), GREEN, 2)
    s.circle(x(128), y(130), 7, GREEN, 3)
    s.circle(x(408), y(186), 7, BLUE, 3)
    s.text(x(128) - 40, y(130) - 102, "from the root", 14, GREEN)
    s.text(x(184), y(284) + 26, "meander: any length", 14, ORANGE)
    s.text(x(296), y(284) + 46, "walk to x", 14, BLUE)
    s.text(x(408), y(284) + 26, "new fat path q′", 14, PURPLE)
    s.text(x(404), y(186) - 14, "x", 14, BLUE)
    s.text(x(268), y(284) + 70, "A schematic lattice with no root, so no arrows and no dead nodes.", 12)
    save(s, "figures/growth/squaring.svg", 810, Int(y(284)) + 84)


# The variants of the rule (docs/other-rules/variants.md).


def before(a: List[Int], b: List[Int]) -> Bool:
    for i in range(len(a)):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def longer(adj: List[List[Int]], v: Int, d: Int, mut used: List[Bool], mut lengths: List[List[Bool]]):
    lengths[v][d] = True
    for w in adj[v]:
        if not used[w]:
            used[w] = True
            longer(adj, w, d + 1, used, lengths)
            used[w] = False


def variant(g: Step, kept: Bool, rootless: Bool) -> Step:
    """One step with arrows kept or forgotten, from node 0 or from every node.

    With arrows kept, tail -> head is an edge of the graph. With arrows
    forgotten it is the birth arrow of an undirected edge.
    """
    var n = g.size()
    var adj = List[List[Int]]()
    for _ in range(n):
        adj.append(List[Int]())
    for e in range(len(g.tail)):
        adj[g.tail[e]].append(g.head[e])
        if not kept:
            adj[g.head[e]].append(g.tail[e])
    var lengths = List[List[Bool]]()
    for _ in range(n):
        lengths.append(List[Bool](length=n, fill=False))
    var used = List[Bool](length=n, fill=False)
    for start in range(n if rootless else 1):
        used[start] = True
        longer(adj, start, 0, used, lengths)
        used[start] = False

    var present = List[Bool](length=(n + 1) * n, fill=False)
    for start in range(n if rootless else 1):
        present[start] = True
    for u in range(n):
        for d in range(n):
            if lengths[u][d]:
                present[(d + 1) * n + u] = True
                for w in adj[u]:
                    present[(d + 1) * n + w] = True

    var out = Step()
    out.words = List[List[Int]]()
    out.names = List[String]()
    out.column = List[Int]()
    out.depth = List[Int]()
    out.copied = List[Bool]()
    out.alive = List[Bool]()
    var index = List[Int](length=(n + 1) * n, fill=-1)
    var met = List[Bool](length=n, fill=False)
    for d in range(n + 1):
        for v in range(n):
            if present[d * n + v]:
                index[d * n + v] = len(out.depth)
                var word = g.words[v].copy()
                word.append(d)
                out.words.append(word^)
                out.names.append(g.names[v] + String(d))
                out.column.append(v)
                out.depth.append(d)
                out.copied.append(not rootless and not met[v])
                out.alive.append(d < n and lengths[v][d])
                met[v] = True
    for u in range(n):
        for d in range(n):
            if not lengths[u][d]:
                continue
            var ends = adj[u].copy()
            ends.append(u)
            for w in ends:
                var a = index[d * n + u]
                var b = index[(d + 1) * n + w]
                if not kept and not before(out.words[a], out.words[b]):
                    a, b = b, a
                out.tail.append(a)
                out.head.append(b)
    return out^


def four_worlds() raises:
    var titles: List[String] = [
        "Rooted, arrows kept: binomial trees, 2^(k−1) (proved)",
        "Rootless, arrows kept: Catalan numbers (proved)",
        "Rooted, arrows forgotten: the current rule, 1, 2, 5, 12, 59, 1189",
        "Rootless, arrows forgotten: doubly exponential (proved)",
    ]
    var sizes = [1, 2, 4, 8, 1, 2, 5, 14, 1, 2, 5, 12, 1, 2, 6, 36]
    var s = Scene()
    var top = 26.0
    for world in range(4):
        var kept = world < 2
        var rootless = world % 2 == 1
        left(s, 20, top, titles[world], INK, 13, True)
        var g = Step()
        var bottom = top
        var at: List[Float64] = [48.0, 138.0, 268.0, 470.0]
        for k in range(4):
            if k > 0:
                g = variant(g, kept, rootless)
            if g.size() != sizes[world * 4 + k]:
                raise Error("a variant has the wrong size")
            left(s, at[k] - 14, top + 22, "G" + String(k + 1) + ": " + String(g.size()))
            var y0 = top + 44

            def x(v: Int) {imm g, imm at, imm k} -> Float64:
                return at[k] + 56 * f(g.column[v])

            def y(v: Int) {imm g, imm y0} -> Float64:
                return y0 + 56 * f(g.depth[v])

            for e in range(len(g.tail)):
                var a = g.tail[e]
                var b = g.head[e]
                var copy = not rootless and g.is_copy_edge(e)
                s.edge(x(a), y(a), x(b), y(b), 4.5, ORANGE if copy else INK, 1.4 if copy else 1.0, 6)
            for v in range(g.size()):
                s.circle(x(v), y(v), 4.5, INK, 2.8 if v == 0 and not rootless else 1.1, "", not g.alive[v])
                bottom = max(bottom, y(v))
        top = bottom + 46
    left(s, 20, top, "Depth runs down; columns are the previous graph's vertices in colex order. Thick ring: next root. Orange: copy of the previous graph.", INK, 12)
    left(s, 20, top + 18, "Arrows: in the top two rules they are the graph's own edges; where arrows are forgotten they are birth arrows.", INK, 12)
    s.dead_key(20, top + 40, "dead: only lassos end there", 12)
    save(s, "figures/plan/four-worlds.svg", 840, Int(top) + 54)


def snake() raises:
    var path = Step()
    for i in range(1, 5):
        path.words.append([i])
        path.names.append(String(i))
        path.column.append(i)
        path.depth.append(0)
        path.copied.append(False)
        path.alive.append(True)
        path.tail.append(i - 1)
        path.head.append(i)
    var u = variant(path, False, True)

    var s = Scene()
    left(s, 20, 24, "A path of length L = 4 in G (rootless rule): the snake in U(G) has length (L+1)(⌊L/2⌋+1) = 15", INK, 13, True)
    for v in range(5):
        s.text(80 + 90 * f(v), 48, "v" + String(v))
    for d in range(4):
        left(s, 24, 70 + 56 * f(d), "d = " + String(d))

    def x(v: Int) -> Float64:
        return 80 + 90 * f(v)

    def y(d: Int) -> Float64:
        return 66 + 56 * f(d)

    for e in range(len(u.tail)):
        var a = u.tail[e]
        var b = u.head[e]
        if u.depth[a] <= 3 and u.depth[b] <= 3:
            s.edge(x(u.column[a]), y(u.depth[a]), x(u.column[b]), y(u.depth[b]), 6, INK, 1, 0, "", 0.45)
    # (vertex, depth) in the order of travel.
    var way = [0, 0, 0, 1, 0, 2, 0, 3, 1, 2, 1, 1, 1, 0, 2, 1, 2, 2, 2, 3, 3, 2, 3, 1, 3, 0, 4, 1, 4, 2, 4, 3]
    for k in range(15):
        var va = way[2 * k]
        var da = way[2 * k + 1]
        var vb = way[2 * k + 2]
        var db = way[2 * k + 3]
        var there = False
        for e in range(len(u.tail)):
            var a = u.tail[e]
            var b = u.head[e]
            var one = u.column[a] == va and u.depth[a] == da and u.column[b] == vb and u.depth[b] == db
            var two = u.column[b] == va and u.depth[b] == da and u.column[a] == vb and u.depth[a] == db
            there = there or one or two
        if not there:
            raise Error("the snake leaves the graph")
        s.edge(x(va), y(da), x(vb), y(db), 6, ORANGE, 3, 8)
    for v in range(5):
        for d in range(4):
            var alive = True
            for i in range(u.size()):
                if u.column[i] == v and u.depth[i] == d:
                    alive = u.alive[i]
            s.circle(x(v), y(d), 6, INK, 1.2, "", not alive)
    left(s, 20, 268, "Grey: edges of U(G) over the path. Orange: the snake; its arrows show the order of travel, not birth.", INK, 12)
    s.dead_key(20, 290, "dead: only lassos end there", 12)
    save(s, "figures/plan/snake.svg", 800, 304)


def loop_substeps() raises:
    var s = Scene()
    left(s, 20, 24, "G3 of the loop-closing rule. Each arrow shows the substep that builds it.", INK, 13, True)
    s.text(190, 58, "a")
    s.text(350, 58, "b")
    for d in range(3):
        left(s, 30, 84 + 80 * f(d), "depth " + String(d))
    var curves: List[String] = [
        "M186 87Q172 120 186 152", "M194 153Q208 120 194 88", "M346 167Q332 200 346 232", "M354 233Q368 200 354 168",
    ]
    for c in curves:
        s.path(c, INK, 1.3)
    s.head(186, 152, 0.4, 0.92, INK, 8)
    s.head(194, 88, -0.4, -0.92, INK, 8)
    s.head(346, 232, 0.4, 0.92, INK, 8)
    s.head(354, 168, -0.4, -0.92, INK, 8)
    s.line(198, 84, 342, 156, INK, 1.3)
    s.head(342, 156, 0.894, 0.447, INK, 8)
    s.line(342, 164, 198, 236, INK, 1.3)
    s.head(198, 236, -0.894, 0.447, INK, 8)
    s.path("M181 237C96 200 96 120 181 83", ORANGE, 2.2)
    s.head(182, 82.5, 0.9, -0.43, ORANGE, 9)
    var cx = [190, 190, 190, 350, 350]
    var cy = [80, 160, 240, 160, 240]
    for i in range(5):
        # Paths from the root of G2 reach a at length 0 and b at length 1 only.
        var alive = (cx[i] == 190 and cy[i] == 80) or (cx[i] == 350 and cy[i] == 160)
        s.circle(f(cx[i]), f(cy[i]), 8, INK, 3.0 if i == 0 else 1.2, "", not alive)
    var lx = [163, 209, 274, 323, 369, 274]
    var ly = [124, 124, 112, 204, 204, 214]
    var words: List[String] = ["1", "1", "1", "2", "2", "2"]
    for i in range(6):
        left(s, f(lx[i]), f(ly[i]), words[i])
    left(s, 100, 164, "2", ORANGE)
    left(s, 20, 278, "Followed forwards, the root (thick ring) needs only arrows that leave it, built at substep 1.", INK, 12)
    left(s, 20, 297, "Walked both ways, it also needs the orange arrow, built at substep 2: the next step would have to wait.", INK, 12)
    s.dead_key(20, 320, "dead: only lassos end there", 12)
    save(s, "figures/loop-substeps.svg", 600, 334)


def main() raises:
    four_worlds()
    snake()
    loop_substeps()
    delays()
    seed()
    detour()
    domino()
    g6_gap()
    fat_path()
    teeth()
    squaring()
