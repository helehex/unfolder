"""The figures of docs/rule/geometry.md.

Run from research/: mojo run -I mojo mojo/draw_geometry.mojo

Columns are the vertices of G in colex order, rows are depths.
"""

from unfolding.history import Step, history
from figures.render import save
from std.math import sqrt

from figures.scene import Scene, NODE, INK, ORANGE, BLUE, num
from unfolding.graph import Graph, Unfolding, path_lengths, unfold


def f(x: Int) -> Float64:
    return Float64(x)


def roots(n: Int) -> List[String]:
    var out = List[String]()
    var word = String("0")
    for _ in range(n):
        out.append(word)
        word += "0"
    return out^


def flat() raises:
    """G3 under U(G3, r) = G4: the copy, the second section, and the weights
    that the projection leaves on G3."""
    var h = history(roots(3))
    var g = h[2].copy()
    var u = h[3].copy()
    var s = Scene()
    var dx = 108.0
    var dy = 84.0
    var r = 15.0

    def x(v: Int) {imm dx} -> Float64:
        return 130 + dx * f(v)

    def y(d: Int) {imm dy} -> Float64:
        return 64 + dy * f(d)

    var rows = u.height()
    var base = y(rows) + 46

    def by(d: Int) {imm base} -> Float64:
        return base + 66 * f(d)

    # The root is column 0, depth 0. The copy sits on the first node of each
    # column; the second section differs only at the root, at depth 2.
    for e in range(len(u.tail)):
        var a = u.tail[e]
        var b = u.head[e]
        var color = INK
        var width = 1.0
        var copy_edge = u.copied[a] and u.copied[b]
        var raised = (u.column[a] == 0 and u.depth[a] == 2 and u.copied[b]) or (
            u.column[b] == 0 and u.depth[b] == 2 and u.copied[a]
        )
        if copy_edge:
            color = ORANGE
            width = 2.8
        elif raised:
            color = BLUE
            width = 2.8
        s.edge(x(u.column[a]), y(u.depth[a]), x(u.column[b]), y(u.depth[b]), r, color, width, 7)
    for i in range(u.size()):
        s.circle(x(u.column[i]), y(u.depth[i]), r, INK, 1.3, dead=not u.alive[i])
        s.label(x(u.column[i]), y(u.depth[i]), u.names[i], r)

    var size = List[Int](length=g.size(), fill=0)
    var lengths = path_lengths(g.graph(), 0)
    for v in range(g.size()):
        for d in range(g.size()):
            size[v] += 1 if lengths[v][d] else 0
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        var x1 = x(a)
        var x2 = x(b)
        s.edge(x1, by(g.depth[a]), x2, by(g.depth[b]), r, ORANGE, 2.0, 7)
        # Beside the edge, on its upper side.
        var run = x2 - x1
        var rise = by(g.depth[b]) - by(g.depth[a])
        var long = sqrt(run * run + rise * rise)
        var side = 1.0 if run > 0 else -1.0
        if rise > 0.4 * long or rise < -0.4 * long:
            side = -side  # a steep edge has another edge above it
        s.text(
            (x1 + x2) / 2 + 13 * side * rise / long,
            (by(g.depth[a]) + by(g.depth[b])) / 2 - 13 * side * run / long + 4,
            String(size[a] + size[b]), 13,
        )
    for v in range(g.size()):
        s.circle(x(v), by(g.depth[v]), r, INK, 1.3)
        s.label(x(v), by(g.depth[v]), g.names[v], r)
        s.text(x(v), by(g.depth[v]) + 32, "2·" + String(size[v]), 12)

    for d in range(rows):
        s.text(84, y(d) + 4, "depth " + String(d), 12, INK, "end")
    s.text(x(2), 26, "G4 = U(G3, r), columns over the vertices of G3", 14)
    s.line(60, base - 46, x(g.size() - 1) + 50, base - 46, INK, 1.0, "3 4", 0.6)
    s.text(84, base - 28, "straight down: π", 12, INK, "start")
    var below = by(g.height() - 1) + 58
    s.text(x(2), below, "orange: the copy. Blue: the root raised to depth 2, the only other flat copy.", 13)
    s.text(x(2), below + 20, "Numbers under π: edges of G4 lying over each edge, |D(a)|+|D(b)|, and loop, 2|D(a)|.", 13)
    s.dead_key(x(1), below + 46)
    save(s, "figures/geometry/flat.svg", Int(x(g.size() - 1)) + 90, Int(below) + 62)


def half(mut s: Scene, x: Float64, y: Float64, r: Float64, side: Int, color: String):
    """The left (side -1) or right (side 1) half of a node's outline."""
    var w = f(side) * r
    var k = 0.5523  # the Bezier handle of a quarter circle
    s.path(
        "M" + num(x) + " " + num(y - r)
        + "C" + num(x + k * w) + " " + num(y - r) + " " + num(x + w) + " " + num(y - k * r) + " " + num(x + w) + " " + num(y)
        + "C" + num(x + w) + " " + num(y + k * r) + " " + num(x + k * w) + " " + num(y + r) + " " + num(x) + " " + num(y + r),
        color,
        3.0,
    )


def surfaces() raises:
    """G4 -> G5 with the lower surface e and the upper surface l."""
    var h = history(roots(4))
    var g = h[3].copy()
    var u = h[4].copy()
    var n = g.size()
    var lengths = path_lengths(g.graph(), 0)
    var low = List[Int](length=n, fill=-1)
    var high = List[Int](length=n, fill=0)
    for v in range(n):
        for d in range(n):
            if lengths[v][d]:
                if low[v] < 0:
                    low[v] = d
                high[v] = d
    var s = Scene()
    var dx = 82.0
    var dy = 92.0
    var r = 15.0

    def x(v: Int) {imm dx} -> Float64:
        return 120 + dx * f(v)

    def y(d: Int) {imm dy} -> Float64:
        return 70 + dy * f(d)

    for e in range(len(u.tail)):
        var a = u.tail[e]
        var b = u.head[e]
        s.edge(x(u.column[a]), y(u.depth[a]), x(u.column[b]), y(u.depth[b]), r, INK, 1.0, 6, "", 0.55)
    for i in range(u.size()):
        var v = u.column[i]
        var d = u.depth[i]
        var e = d == low[v]
        var l = d == high[v]
        if e and l:
            half(s, x(v), y(d), r, -1, ORANGE)
            half(s, x(v), y(d), r, 1, BLUE)
        else:
            var color = ORANGE if e else (BLUE if l else INK)
            s.circle(x(v), y(d), r, color, 3.0 if e or l else 1.2, dead=not u.alive[i])
        s.label(x(v), y(d), u.names[i], r)
    for v in range(n):
        s.text(x(v), 30, g.names[v], 12)
    s.text(78, 30, "vertex", 12, INK, "end")
    var rows = u.height()
    for d in range(rows):
        s.text(78, y(d) + 4, "depth " + String(d), 12, INK, "end")
    var below = y(rows - 1) + 52
    var mid = x(n // 2)
    s.text(mid, below, "orange: e, the shortest path length (changes by 1 across every edge of G4).", 13)
    s.text(mid, below + 20, "blue: l, the longest (jumps by up to 3). Live nodes of a column are e, e+2, ..., l.", 13)
    s.dead_key(mid - 90, below + 46)
    save(s, "figures/geometry/surfaces.svg", Int(x(n - 1)) + 60, Int(below) + 62)


def ring() raises:
    """U(C4, r) and its four sections, which form a distributive lattice."""
    var g = Graph(4)
    for v in range(4):
        g.add_edge(v, (v + 1) % 4)
    var u = unfold(g, 0)
    var lengths = path_lengths(g, 0)
    var column: List[Int] = [0, 1, 3, 2]
    var s = Scene()

    def x(v: Int) {imm column} -> Float64:
        return 100 + 86 * f(column[v])

    def y(d: Int) -> Float64:
        return 60 + 76 * f(d)

    var r = 13.0
    var deepest = 0
    for a in range(u.graph.size()):
        deepest = max(deepest, u.depth[a])
        for b in u.graph.adj[a]:
            if a < b:
                s.edge(x(u.vertex[a]), y(u.depth[a]), x(u.vertex[b]), y(u.depth[b]), r, INK, 1.2, 0)
    for i in range(u.graph.size()):
        s.circle(x(u.vertex[i]), y(u.depth[i]), r, INK, 1.3, dead=not u.alive[i])
    var names = ["0", "1", "3", "2"]
    for c in range(4):
        s.text(100 + 86 * f(c), 28, names[c], 13)
    s.text(60, 28, "vertex", 12, INK, "end")
    for d in range(deepest + 1):
        s.text(60, y(d) + 4, "depth " + String(d), 12, INK, "end")
    s.text(229, y(deepest) + 46, "U(C4, 0), plain edges: C4 is not from a history", 13)

    # Every section, by brute force over one depth per column.
    var found = List[List[Int]]()
    var span = deepest + 1
    for code in range(span * span * span * span):
        var h = List[Int]()
        var rest = code
        for _ in range(4):
            h.append(rest % span)
            rest //= span
        var ok = True
        for a in range(4):
            var node = False
            for i in range(u.graph.size()):
                node = node or (u.vertex[i] == a and u.depth[i] == h[a])
            ok = ok and node
            for b in g.adj[a]:
                if abs(h[a] - h[b]) != 1:
                    ok = False
                else:
                    var low = a if h[a] < h[b] else b
                    ok = ok and h[low] < 4 and lengths[low][h[low]]
        if ok:
            found.append(h^)
    if len(found) != 4:
        raise Error("the figure says four sections")

    # The four are comparable, so the lattice is a chain: order them by total.
    var total = List[Int]()
    for h in found:
        total.append(h[0] + h[1] + h[2] + h[3])
    var px = List[Float64](length=4, fill=560.0)
    var py = List[Float64](length=4, fill=0.0)
    var at = List[Int](length=4, fill=0)
    for i in range(4):
        var k = 0
        for j in range(4):
            k += 1 if total[j] < total[i] else 0
        at[k] = i
        py[i] = 72 + 124 * f(k)
    for k in range(3):
        var i = at[k]
        var j = at[k + 1]
        var flip = 0
        for v in range(4):
            if found[i][v] > found[j][v]:
                raise Error("not a chain")
            flip += 1 if found[i][v] < found[j][v] else 0
        s.line(px[i] - 15, py[i] + 45, px[j] - 15, py[j] - 45, INK, 1.2)
        var words = String(flip) + " vertex moves" if flip == 1 else String(flip) + " vertices move"
        s.text(px[i] - 5, (py[i] + py[j]) / 2 + 4, words, 12, INK, "start")
    for i in range(4):
        # U again, small and faint, with the section on it.
        def sx(v: Int) {imm column, imm px, imm i} -> Float64:
            return px[i] - 60 + 30 * f(column[v])

        def sy(d: Int) {imm py, imm i} -> Float64:
            return py[i] - 40 + 20 * f(d)

        for a in range(u.graph.size()):
            for b in u.graph.adj[a]:
                if a < b:
                    s.edge(
                        sx(u.vertex[a]), sy(u.depth[a]), sx(u.vertex[b]), sy(u.depth[b]),
                        0, INK, 0.8, 0, "", 0.4,
                    )
        for v in range(4):
            for w in g.adj[v]:
                if v < w:
                    s.edge(sx(v), sy(found[i][v]), sx(w), sy(found[i][w]), 3, ORANGE, 2.2, 0)
        for v in range(4):
            s.circle(sx(v), sy(found[i][v]), 3, ORANGE, 1.8)
        var text = String("h = ")
        for c in range(4):
            var v = 0
            for w in range(4):
                if column[w] == c:
                    v = w
            text += String(found[i][v])
        s.text(px[i] + 52, py[i] + 4, text, 12, INK, "start")
    s.text(575, 510, "the four flat copies, a chain: the distance first", 13)
    var height = max(Int(y(deepest)) + 70, 526)
    save(s, "figures/geometry/ring.svg", 760, height)


def main() raises:
    flat()
    surfaces()
    ring()
