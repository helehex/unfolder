"""The figures of docs/walks.md, each checked before it is drawn.

Run from research/: mojo run -I mojo mojo/draw_walks.mojo

History 0^w. Columns are the vertices of the previous graph in colex order, rows are
depths, and grey arrows are birth arrows.
"""

from std.math import sqrt

from figures.scene import SMALL, Scene, INK, ORANGE, BLUE, PURPLE, GREEN
from figures.render import save
from figures.history import Step, history, next_step
from figures.layout import Positions, columns, row_height, max_span
from walks import law_of
from walk_length import tails
from unfolding.limit import next_ball, one_vertex


struct Panel(Copyable, Movable):
    var x: List[Float64]
    var y: List[Float64]
    var right: Float64
    var bottom: Float64

    def __init__(out self, g: Step, left: Float64, top: Float64, dx: Float64, least: Float64, r: Float64):
        var rank = List[Int]()
        for c in range(g.width()):
            rank.append(c)
        var dy = max(least, row_height(max_span(g, rank), dx, r + 3))
        var p = columns(g, rank, dx, dy)
        self.x = List[Float64]()
        self.y = List[Float64]()
        self.right = left
        self.bottom = top
        for v in range(g.size()):
            self.x.append(left + p.x[v])
            self.y.append(top + p.y[v])
            self.right = max(self.right, left + p.x[v])
            self.bottom = max(self.bottom, top + p.y[v])


def step_of(path: List[Int], a: Int, b: Int) -> Int:
    """The index k with {path[k], path[k+1]} = {a, b}, or -1."""
    for k in range(len(path) - 1):
        if (path[k] == a and path[k + 1] == b) or (path[k] == b and path[k + 1] == a):
            return k
    return -1


def draw(mut s: Scene, g: Step, p: Panel, r: Float64, named: Bool, path: List[Int]):
    """A graph of the history with birth arrows; `path` in orange, arrowed as travelled."""
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        var k = step_of(path, a, b)
        if k < 0:
            s.edge(p.x[a], p.y[a], p.x[b], p.y[b], r, INK, 1.2, 7, "", 0.6)
        else:
            var u = path[k]
            var w = path[k + 1]
            s.edge(p.x[u], p.y[u], p.x[w], p.y[w], r, ORANGE, 2.6, 9)
    for v in range(g.size()):
        var onto = False
        for u in path:
            onto = onto or u == v
        var color = ORANGE if onto else INK
        s.circle(p.x[v], p.y[v], r, color, 1.4, "", not g.alive[v])
        if named:
            s.name(p.x[v], p.y[v], g.label(v))


def heads(mut s: Scene, g: Step, of: Step, p: Panel, dx: Float64, left: Float64, top: Float64):
    """Column names (vertices of the graph before) and depth numbers."""
    for c in range(g.width()):
        s.text(left + dx * Float64(c), top - 18, of.label(c), 12)
    var deepest = List[Bool](length=g.height(), fill=False)
    for v in range(g.size()):
        if not deepest[g.depth[v]]:
            deepest[g.depth[v]] = True
            s.text(left - 30, p.y[v] + 4, String(g.depth[v]), 12, INK, "end")


def node_over(g: Step, column: Int, depth: Int) raises -> Int:
    for v in range(g.size()):
        if g.column[v] == column and g.depth[v] == depth:
            return v
    raise Error("no such node")


def lift(u: Step, walk: List[Int]) raises -> List[Int]:
    """The nodes (walk[d], d) of U, checked to be joined."""
    var out = List[Int]()
    for d in range(len(walk)):
        out.append(node_over(u, walk[d], d))
    var g = u.graph()
    for d in range(len(walk) - 1):
        if not g.has_edge(out[d], out[d + 1]):
            raise Error("a walk that is not in U")
    return out^


def longest(g: List[List[Int]], mut walk: List[Int], mut used: List[Bool], mut best: List[Int]):
    """The longest path, then one step back to a visited vertex."""
    var v = walk[len(walk) - 1]
    var back = -1
    for u in g[v]:
        if used[u] and len(walk) > 1 and u != walk[len(walk) - 2]:
            back = u
    if back >= 0 and len(walk) + 1 > len(best):
        best = walk.copy()
        best.append(back)
    for u in g[v]:
        if not used[u]:
            used[u] = True
            walk.append(u)
            longest(g, walk, used, best)
            _ = walk.pop()
            used[u] = False


def choices(h: List[Step]) raises:
    """One lasso on G4 is one descending path of G5."""
    ref g = h[3]
    var r = g.find("0000")
    var graph = g.graph()
    var walk: List[Int] = [r]
    var used = List[Bool](length=g.size(), fill=False)
    used[r] = True
    var best = List[Int]()
    longest(graph.adj, walk, used, best)
    var down = lift(h[4], best)

    var s = Scene()
    var dx = 46.0
    var left = 60.0
    var a = Panel(g, left, 96, 56, 66, SMALL)
    var x2 = a.right + 110
    var b = Panel(h[4], x2, 96, dx, 62, 4)
    s.text((left + a.right) / 2, 26, "a lasso on G4", 15)
    s.text((x2 + b.right) / 2, 26, "the same walk in G5 = U(G4): node (vertex, step)", 15)
    heads(s, g, h[2], a, 56, left, 96)
    heads(s, h[4], g, b, dx, x2, 96)
    draw(s, g, a, SMALL, True, best)
    draw(s, h[4], b, 4, False, down)
    var bottom = max(a.bottom, b.bottom)
    var text = String("orange: the orbit of the root under one choice function, arrowed as walked:")
    s.text(left - 30, bottom + 40, text, 13, INK, "start")
    var names = String("")
    for i in range(len(best)):
        names += (" \u2192 " if i > 0 else "") + g.label(best[i])
    s.text(left - 30, bottom + 60, names, 13, ORANGE, "start")
    s.text(left - 30, bottom + 80, "grey: birth arrows. It stops at the first repeat; in G5 it only goes down.", 13, INK, "start")
    s.dead_key(left - 30, bottom + 102)
    save(s, "figures/walks/choices.svg", Int(b.right + 50), Int(bottom + 118))


def mass(h: List[Step]) raises:
    """How likely each edge of G5 is, for a uniform choice function on G4."""
    ref g = h[3]
    var r = g.find("0000")
    var graph = g.graph()
    var law = law_of(graph, r, 0.0)
    ref u = h[4]
    var s = Scene()
    var dx = 50.0
    var left = 70.0
    var p = Panel(u, left, 96, dx, 66, 4)
    var total = List[Float64](length=u.height(), fill=0.0)
    for e in range(len(u.tail)):
        var a = u.tail[e]
        var b = u.head[e]
        var top = a if u.depth[a] < u.depth[b] else b
        var v = u.column[top]
        var d = u.depth[top]
        var chance = law.q[d * law.n + v] / Float64(len(graph.adj[v]) + 1)
        total[d] += chance
        s.edge(p.x[a], p.y[a], p.x[b], p.y[b], 4, INK, 0.6 + 9 * sqrt(chance), 6, "", 0.35 + 0.65 * sqrt(sqrt(chance)))
    for v in range(u.size()):
        s.circle(p.x[v], p.y[v], 4, INK, 1.4, "", not u.alive[v])
    heads(s, u, g, p, dx, left, 96)
    s.text((left + p.right) / 2, 26, "G5: each edge as thick as the chance (square root) that a random lasso on G4 takes it", 15)
    s.text(p.right + 24, 78, "still going", 13, INK, "start")
    var done = List[Bool](length=u.height(), fill=False)
    for v in range(u.size()):
        var d = u.depth[v]
        if not done[d]:
            done[d] = True
            var alive = 0.0
            for c in range(g.size()):
                alive += law.q[d * law.n + c] if d < law.n else 0.0
            var t = String(Int(alive * 10000 + 0.5))
            while t.byte_length() < 5:
                var padded = "0" + t
                t = padded^
            var shown = String(t[byte = 0 : 1]) + "." + String(t[byte = 1 : 5])
            s.text(p.right + 24, p.y[v] + 4, shown, 13, ORANGE, "start")
    s.dead_key(left - 30, p.bottom + 40)
    s.text(left - 30, p.bottom + 62, "grey arrows are birth arrows", 13, INK, "start")
    save(s, "figures/walks/mass.svg", Int(p.right + 110), Int(p.bottom + 80))


def spliced(g: List[List[Int]], law_q: List[Float64], mut walk: List[Int], mut best: List[Int]):
    """The shortest walk down U that repeats a vertex of G before its last step."""
    var n = len(g)
    var d = len(walk) - 1
    var v = walk[d]
    var seen = List[Bool](length=n, fill=False)
    var repeated_before = False
    for i in range(len(walk)):
        if seen[walk[i]] and i < d:
            repeated_before = True
        seen[walk[i]] = True
    if repeated_before:
        if len(best) == 0 or len(walk) < len(best):
            best = walk.copy()
        return
    if d >= n or law_q[d * n + v] <= 0:
        return
    var next = g[v].copy()
    next.append(v)
    for u in next:
        walk.append(u)
        spliced(g, law_q, walk, best)
        _ = walk.pop()


def merged_walk(h: List[Step]) raises:
    """A walk down G4 that is no lasso on G3, and the lassos it is made of."""
    ref g = h[3]
    var r = g.find("0000")
    var graph = g.graph()
    var law = law_of(graph, r, 0.0)
    var walk: List[Int] = [r]
    var best = List[Int]()
    spliced(graph.adj, law.q, walk, best)
    if len(best) == 0:
        raise Error("no spliced walk")
    var down = lift(h[4], best)

    var s = Scene()
    var left = 60.0
    var a = Panel(g, left, 96, 56, 66, SMALL)
    var x2 = a.right + 120
    var b = Panel(h[4], x2, 96, 46, 62, 4)
    s.text((left + a.right) / 2, 26, "G4", 15)
    s.text((x2 + b.right) / 2, 26, "G5 = U(G4): a walk down that no lasso makes", 15)
    heads(s, g, h[2], a, 56, left, 96)
    heads(s, h[4], g, b, 46, x2, 96)
    draw(s, g, a, SMALL, True, List[Int]())
    draw(s, h[4], b, 4, False, down)
    var bottom = max(a.bottom, b.bottom)
    var names = String("orange, read on G4: ")
    for i in range(len(best)):
        names += (" \u2192 " if i > 0 else "") + g.label(best[i])
    s.text(left - 30, bottom + 40, names, 13, ORANGE, "start")
    s.text(left - 30, bottom + 60, "Back at [1, 2, 4], a lasso would stop. At the node ([1, 2, 4], step 3) it takes over a path's history and goes on.", 13, INK, "start")
    s.text(left - 30, bottom + 80, "grey: birth arrows; orange: order of travel", 13, INK, "start")
    s.dead_key(left - 30, bottom + 102)
    save(s, "figures/walks/spliced.svg", Int(max(b.right + 50, left + 520)), Int(bottom + 118))
    print(names)


def percent(x: Float64) -> String:
    var t = Int(x * 1000 + 0.5)
    if t % 10 == 0:
        return String(t // 10) + "%"
    return String(t // 10) + "." + String(t % 10) + "%"


def unfolded(g: Step, root: Int) -> Step:
    return next_step(g, root)


def state(mut s: Scene, g: Step, of: Step, root: Int, left: Float64, top: Float64, title: String) raises -> Float64:
    """One state (G_k, r_k): the root ringed, and beside each node the chance that
    it is the next root. Returns the lower edge."""
    var graph = g.graph()
    var law = law_of(graph, root, 0.0)
    var p = Panel(g, left, top, 140, 72, SMALL)
    draw(s, g, p, SMALL, True, List[Int]())
    s.circle(p.x[root], p.y[root], SMALL, ORANGE, 3.5)
    var next = unfolded(g, root)
    for x in range(next.size()):
        var i = next.depth[x] * law.n + next.column[x]
        var stop = law.p[i] - law.q[i]
        if stop > 1e-12:
            # The next root is the node (vertex, step); it is written under its vertex.
            var v = next.column[x]
            var row = 0
            for y in range(x):
                var j = next.depth[y] * law.n + next.column[y]
                if next.column[y] == v and law.p[j] - law.q[j] > 1e-12:
                    row += 1
            s.text(p.x[v] + 7, p.y[v] + 10 + 13.0 * Float64(row), next.label(x) + " " + percent(stop), 11, ORANGE, "start")
    s.text((left + p.right) / 2, top - 30, title, 14)
    return p.bottom


def observer() raises:
    """The first steps of the history an observer makes by walking."""
    var s = Scene()
    var h2 = history(["0"])
    var h3 = history(["0", "01"])
    s.text(20, 24, "Thick outline: the observer r_k. Orange: the next observer (a node of the next graph) and its chance,", 13, INK, "start")
    s.text(20, 42, "written at the vertex where the walk ends. Grey arrows are birth arrows.", 13, INK, "start")
    var low = state(s, h2[1], h2[0], h2[1].find("01"), 60, 104, "G2, probability 1")
    low = max(low, state(s, h3[2], h3[1], h3[2].find("011"), 400, 104, "G3 with r3 = " + h3[2].label(h3[2].find("011")) + ": 50%"))
    var top = low + 90
    var below = top
    var roots: List[String] = ["011", "002", "012"]
    var shares: List[String] = ["50%", "25%", "25%"]
    for i in range(3):
        var h = history(["0", "01", roots[i]])
        ref g = h[3]
        var left = 60 + 420.0 * Float64(i)
        var law = law_of(h[2].graph(), h[2].find(roots[i]), 0.0)
        var p = Panel(g, left, top, 50, 62, SMALL)
        draw(s, g, p, SMALL, True, List[Int]())
        s.text((left + p.right) / 2, top - 30, "G4 after r3 = " + h[2].label(h[2].find(roots[i])) + ": " + shares[i], 14)
        below = max(below, p.bottom)
    s.dead_key(20, below + 44)
    save(s, "figures/walks/observer.svg", 1330, Int(below + 62))


def tail_plot() raises:
    """P(tau > m) on G_k along 0^w, from balls about the origin."""
    var s = Scene()
    var left = 70.0
    var bottom = 420.0
    var wide = 600.0
    var high = 360.0
    var last = 40
    var colors: List[String] = [ORANGE, BLUE, PURPLE, GREEN]
    var ball = one_vertex()
    var px = List[Float64](length=4, fill=0.0)
    var py = List[Float64](length=4, fill=0.0)
    for k in range(2, last + 1):
        ball = next_ball(ball, 4)
        ball.root = 0
        var t = tails(ball, 4)
        var x = left + wide * Float64(k - 2) / Float64(last - 2)
        for m in range(4):
            var y = bottom - high * t[m + 1]
            if k > 2:
                s.line(px[m], py[m], x, y, colors[m], 2.2)
            px[m] = x
            py[m] = y
    s.line(left, bottom, left + wide, bottom, INK, 1.2)
    s.line(left, bottom, left, bottom - high, INK, 1.2)
    for i in range(5):
        var y = bottom - high * Float64(i) / 4
        s.line(left - 5, y, left, y, INK, 1.2)
        var tick: List[String] = ["0", "0.25", "0.5", "0.75", "1"]
        s.text(left - 10, y + 4, tick[i], 12, INK, "end")
    for k in [2, 10, 20, 30, 40]:
        var x = left + wide * Float64(k - 2) / Float64(last - 2)
        s.line(x, bottom, x, bottom + 5, INK, 1.2)
        s.text(x, bottom + 20, String(k), 12)
    for m in range(4):
        s.text(left + wide + 12, py[m] + 4, "more than " + String(m + 1) + (" step" if m == 0 else " steps"), 13, colors[m], "start")
    s.text(left + wide / 2, bottom + 42, "k", 13)
    s.text(left - 40, 30, "chance that a random lasso on G_k, from the origin, is longer than m steps (history 0^w)", 14, INK, "start")
    save(s, "figures/walks/tail.svg", Int(left + wide + 140), Int(bottom + 58))


def main() raises:
    var h = history(["0", "00", "000", "0000"])
    choices(h)
    mass(h)
    merged_walk(h)
    observer()
    tail_plot()
