"""The figures of docs/geometry.md.

Run from research/: mojo run -I mojo mojo/draw_geometry.mojo

Columns are the vertices of G in colex order, rows are depths.
"""

from figures.history import Step, history
from figures.render import save
from figures.scene import SMALL, Scene, NODE, INK, ORANGE, BLUE, PURPLE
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
    var r = SMALL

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
        s.name(x(u.column[i]), y(u.depth[i]), u.label(i))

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
        s.text(
            (x1 + x2) / 2 + 8, (by(g.depth[a]) + by(g.depth[b])) / 2 - 14,
            String(size[a] + size[b]), 13,
        )
    for v in range(g.size()):
        s.circle(x(v), by(g.depth[v]), r, INK, 1.3)
        s.name(x(v), by(g.depth[v]), g.label(v))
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
    var r = SMALL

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
        var color = INK
        if d == low[v]:
            color = PURPLE if d == high[v] else ORANGE
        elif d == high[v]:
            color = BLUE
        s.circle(x(v), y(d), r, color, 1.2 if color == INK else 3.0, dead=not u.alive[i])
        s.name(x(v), y(d), u.label(i))
    for v in range(n):
        s.text(x(v), 30, g.label(v), 12)
    s.text(78, 30, "vertex", 12, INK, "end")
    var rows = u.height()
    for d in range(rows):
        s.text(78, y(d) + 4, "depth " + String(d), 12, INK, "end")
    var below = y(rows - 1) + 52
    var mid = x(n // 2)
    s.text(mid, below, "orange: e, the shortest path length (changes by 1 across every edge of G4).", 13)
    s.text(mid, below + 20, "blue: l, the longest (jumps by up to 3); purple: both. Live nodes of a column are e, e+2, ..., l.", 13)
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
        py[i] = 60 + 108 * f(k)
    for k in range(3):
        var i = at[k]
        var j = at[k + 1]
        var flip = 0
        for v in range(4):
            if found[i][v] > found[j][v]:
                raise Error("not a chain")
            flip += 1 if found[i][v] < found[j][v] else 0
        s.line(px[i], py[i] + 30, px[j], py[j] - 30, INK, 1.2)
        var words = String(flip) + " vertex moves" if flip == 1 else String(flip) + " vertices move"
        s.text(px[i] + 10, (py[i] + py[j]) / 2 + 4, words, 12, INK, "start")
    for i in range(4):
        # A small picture of the section: its heights over the four columns.
        for v in range(4):
            for w in g.adj[v]:
                if column[v] < column[w]:
                    s.line(
                        px[i] - 45 + 30 * f(column[v]), py[i] - 20 + 9 * f(found[i][v]),
                        px[i] - 45 + 30 * f(column[w]), py[i] - 20 + 9 * f(found[i][w]),
                        ORANGE, 2.0,
                    )
        for v in range(4):
            s.circle(px[i] - 45 + 30 * f(column[v]), py[i] - 20 + 9 * f(found[i][v]), 3, ORANGE, 1.6)
        var text = String("h = ")
        for c in range(4):
            var v = 0
            for w in range(4):
                if column[w] == c:
                    v = w
            text += String(found[i][v])
        s.text(px[i] + 58, py[i] + 4, text, 12, INK, "start")
    s.text(580, 436, "the four flat copies, a chain: the distance first", 13)
    var height = max(Int(y(deepest)) + 70, 456)
    save(s, "figures/geometry/ring.svg", 760, height)


def main() raises:
    flat()
    surfaces()
    ring()
