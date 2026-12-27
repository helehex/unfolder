"""Draws the figures of the notes.

Run from research/:

    mojo run -I mojo mojo/draw_figures.mojo

One function per figure, laid out by hand; `draw.mojo` draws any history without
writing a function. Both write TikZ (figures/tex/) and render it. The conventions are in docs/conventions.md; a figure that departs
from one says why on the drawing.
"""

from figures.scene import Scene, NODE, num, INK, ORANGE, BLUE, PURPLE, GREEN
from figures.render import save
from figures.layout import row_height, max_span
from figures.labels import Labeller
from figures.draw_history import edge_label
from figures.history import Step, next_step, history, within, limit_ball
from unfolding.graph import Graph, unfold
from unfolding.symmetry import isomorphic
from unfolding.limit import one_vertex, next_ball


def f(x: Int) -> Float64:
    return Float64(x)


def strings(*items: String) -> List[String]:
    var out = List[String]()
    for s in items:
        out.append(s)
    return out^


@fieldwise_init
struct Layout(Copyable, Movable):
    """Where a step's nodes go: true (column, depth) positions."""

    var x0: Float64
    var y0: Float64
    var dx: Float64
    var dy: Float64
    var r: Float64

    def x(self, g: Step, v: Int) -> Float64:
        return self.x0 + self.dx * f(g.column[v])

    def y(self, g: Step, v: Int) -> Float64:
        return self.y0 + self.dy * f(g.depth[v])


def rows(g: Step, dx: Float64, r: Float64, at_least: Float64) -> Float64:
    """Row height at which no edge passes through another node."""
    var rank = List[Int]()
    for c in range(g.width()):
        rank.append(c)
    return max(at_least, row_height(max_span(g, rank), dx, r + 2))


def edge(mut s: Scene, g: Step, p: Layout, e: Int, color: String, width: Float64, arrow: Float64, dash: String = ""):
    var a = g.tail[e]
    var b = g.head[e]
    s.edge(p.x(g, a), p.y(g, a), p.x(g, b), p.y(g, b), p.r, color, width, arrow, dash)


def node(mut s: Scene, g: Step, p: Layout, v: Int, color: String, width: Float64, label: Bool):
    s.circle(p.x(g, v), p.y(g, v), p.r, color, width, "", not g.alive[v])
    if label:
        s.label(p.x(g, v), p.y(g, v), g.label(v), p.r)


def legend_line(mut s: Scene, x: Float64, y: Float64, color: String, label: String, dash: String = ""):
    s.line(x, y - 4, x + 26, y - 4, color, 2.2, dash)
    s.text(x + 34, y, label, 13, INK, "start")


def legend_ring(mut s: Scene, x: Float64, y: Float64, color: String, width: Float64, label: String):
    s.circle(x + 8, y - 4, 8, color, width)
    s.text(x + 22, y, label, 13, INK, "start")


# The stationary history and its edge labels.


def stationary() raises:
    var h = history(strings("0", "00", "000"))
    var s = Scene()
    var x = 30.0
    for k in range(len(h)):
        ref g = h[k]
        var p = Layout(x, 62, 50, 70, NODE)
        s.text(x + p.dx * f(g.width() - 1) / 2, 24, "G" + String(k + 1), 16)
        for e in range(len(g.tail)):
            var c = g.is_copy_edge(e)
            edge(s, g, p, e, ORANGE if c else INK, 2.2 if c else 1.2, 9)
        for v in range(g.size()):
            node(s, g, p, v, INK, 3.5 if v == 0 else 1.2, True)
        x += p.dx * f(g.width() - 1) + 84
    var y = 62 + 3 * 70 + 52.0
    legend_line(s, 30, y, ORANGE, "copy of the previous graph")
    legend_ring(s, 270, y, INK, 3.5, "next root")
    s.dead_key(390, y)
    s.text(30, y + 24, "columns: vertices of the previous graph, colex order; depth runs down", 13, INK, "start")
    save(s, "figures/stationary.svg", Int(x) - 37, Int(y) + 40)


def labelled_g4(signature: Bool) raises:
    var h = history(strings("0", "00", "000"))
    ref g = h[3]
    var s = Scene()
    var p = Layout(46, 40, 126, 104, NODE)
    var colors = [String(INK), INK, BLUE, GREEN, PURPLE]
    var labels = Labeller()
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        labels.add(p.x(g, a), p.y(g, a), p.x(g, b), p.y(g, b))
    for e in range(len(g.tail)):
        var born = g.common(e) + 1
        var label = edge_label(g, e, "signature" if signature else "birth")
        labels.draw(s, e, label, p.r, colors[born], 1.8, 9)
    for v in range(g.size()):
        node(s, g, p, v, INK, 3.5 if v == 0 else 1.2, True)
    var y = 40 + 3 * 104 + 60.0
    for k in range(2, 5):
        legend_line(s, 30 + f(k - 2) * 160, y, colors[k], "born in G" + String(k))
    legend_ring(s, 520, y, INK, 3.5, "next root")
    s.dead_key(30, y + 24)
    var w = Int(46 + 126 * f(g.width() - 1) + 50)
    save(s, "figures/signature.svg" if signature else "figures/birth.svg", w, Int(y) + 40)


def replay() raises:
    """History 0, 00, 002: the copy, and the old graph rebuilt a second time."""
    var h = history(strings("0", "00", "002"))
    var s = Scene()
    var x = 30.0
    var roots = strings("0", "00", "002", "")
    # Edges of the replay: the unfolding of the old graph where the root sits.
    var tails: List[List[String]] = [strings(), strings(), strings("000"), strings("0020", "0020", "0111", "0022")]
    var heads: List[List[String]] = [strings(), strings(), strings("001"), strings("0021", "0111", "0112", "0111")]
    for k in range(len(h)):
        ref g = h[k]
        var p = Layout(x, 62, 50, 70, NODE)
        s.text(x + p.dx * f(g.width() - 1) / 2, 24, "G" + String(k + 1), 16)
        for e in range(len(g.tail)):
            var copy = k > 1 and g.is_copy_edge(e)
            var again = False
            for i in range(len(tails[k])):
                if g.names[g.tail[e]] == tails[k][i] and g.names[g.head[e]] == heads[k][i]:
                    again = True
            var color = ORANGE if copy else (BLUE if again else INK)
            edge(s, g, p, e, color, 2.2 if copy or again else 1.2, 9)
            if copy and again:
                edge(s, g, p, e, BLUE, 2.2, 0, "7 7")
        for v in range(g.size()):
            var next_root = g.names[v] == roots[k]
            node(s, g, p, v, INK, 3.5 if next_root else 1.2, True)
            if g.merge(v):
                s.circle(p.x(g, v), p.y(g, v), p.r + 5, PURPLE, 2)
        x += p.dx * f(g.width() - 1) + 84
    var y = 62 + 4 * 70 + 52.0
    legend_line(s, 30, y, ORANGE, "copy (shortest paths)")
    legend_line(s, 230, y, BLUE, "replay (old graph rebuilt)")
    legend_ring(s, 470, y, INK, 3.5, "next root")
    legend_ring(s, 590, y, PURPLE, 2, "merge")
    s.dead_key(30, y + 24)
    save(s, "figures/seq_002.svg", max(Int(x) - 37, 680), Int(y) + 40)


def settle() raises:
    var h = history(strings("0", "01", "011", "0111", "01111"))
    var s = Scene()
    var x = 30.0
    for k in range(1, len(h)):
        ref g = h[k]
        var p = Layout(x, 52, 32, 86, 5)
        var root = String("0")
        for _ in range(k):
            root += "1"
        var wide = 0
        for v in range(g.size()):
            if g.depth[v] <= 5:
                wide = max(wide, g.column[v])
        s.text(x + p.dx * f(wide) / 2, 24, "G" + String(k + 1), 16)
        # The ball of radius k - 1 about the origin no longer changes.
        for e in range(len(g.tail)):
            var deepest = max(g.depth[g.tail[e]], g.depth[g.head[e]])
            if deepest > 5:
                continue
            var done = deepest <= k - 1
            edge(s, g, p, e, ORANGE if done else INK, 1.8 if done else 1.0, 6)
        for v in range(g.size()):
            if g.depth[v] > 5:
                continue
            var done = g.depth[v] <= k - 1
            node(s, g, p, v, ORANGE if done else INK, 1.4, False)
            if g.names[v] == root:
                s.circle(p.x(g, v), p.y(g, v), p.r + 4, INK, 3)
        x += p.dx * f(wide) + 52
    var y = 52 + 5 * 86 + 40.0
    legend_line(s, 30, y, ORANGE, "settled: the same in every later graph")
    legend_ring(s, 320, y, INK, 3, "next root")
    s.text(440, y, "Only depths 0 to 5 are drawn; node labels are left out.", 13, INK, "start")
    s.dead_key(30, y + 24, "dashed: dead, only lassos end there (not because of the cut)")
    save(s, "figures/settle.svg", max(Int(x) - 20, 820), Int(y) + 40)


def thumb(mut s: Scene, g: Step, x: Float64, y: Float64, dx: Float64, dy: Float64, r: Float64, color: String, arrow: Float64):
    var p = Layout(x, y, dx, dy, r)
    for e in range(len(g.tail)):
        edge(s, g, p, e, INK, 0.9, arrow)
    for v in range(g.size()):
        node(s, g, p, v, color, 1.3, False)


def step_arrow(mut s: Scene, x: Float64, y1: Float64, y2: Float64):
    """An unfolding step, drawn double so that it does not look like an edge."""
    s.line(x - 3, y1, x - 3, y2 - 6, INK, 1.4)
    s.line(x + 3, y1, x + 3, y2 - 6, INK, 1.4)
    s.path("M" + num(x - 8) + " " + num(y2 - 9) + "L" + num(x) + " " + num(y2) + "L" + num(x + 8) + " " + num(y2 - 9), INK, 1.4)


def rank(g: Step) -> Int:
    return len(g.tail) - g.size() + 1


def space_and_gallery() raises:
    var h = history(strings("0", "00"))
    var g3 = h[2].copy()
    var kinds = List[Step]()
    var kind_of = List[Int]()
    for r in range(g3.size()):
        var g = next_step(g3, r)
        var found = -1
        for i in range(len(kinds)):
            if isomorphic(kinds[i].graph(), g.graph()):
                found = i
        if found < 0:
            found = len(kinds)
            kinds.append(g^)
        kind_of.append(found)

    var fives = List[List[Step]]()
    var seen = List[Graph]()
    for i in range(len(kinds)):
        var row = List[Step]()
        for r in range(kinds[i].size()):
            var g = next_step(kinds[i], r)
            var gg = g.graph()
            var new = True
            for old in seen:
                if isomorphic(old, gg):
                    new = False
                    break
            if new:
                seen.append(gg^)
                row.append(g^)
        fives.append(row^)
    print("distinct G4:", len(kinds), " distinct G5:", len(seen))

    var colors = [String(BLUE), ORANGE, PURPLE, GREEN]
    var s = Scene()
    var mid = 450.0
    thumb(s, h[0], mid, 30, 26, 30, 7, INK, 0)
    step_arrow(s, mid, 40, 66)
    thumb(s, h[1], mid, 80, 26, 30, 7, INK, 6)
    step_arrow(s, mid, 123, 148)
    thumb(s, g3, mid - 13, 162, 26, 40, 6, INK, 6)
    var p3 = Layout(mid - 13, 162, 26, 40, 6)
    for r in range(g3.size()):
        s.circle(p3.x(g3, r), p3.y(g3, r), 10, colors[kind_of[r]], 2.2)
    for k in range(1, 4):
        s.text(30, [0.0, 68.0, 200.0, 360.0][k], "G" + String(k + 1), 15)
    s.text(30, 34, "G1", 15)
    for i in range(len(kinds)):
        ref g = kinds[i]
        var cx = 150 + 210 * f(i)
        s.edge(mid + 30 * (f(i) - 1.5), 256, cx, 310, 4, colors[i], 1.6, 9)
        thumb(s, g, cx - 13.0 * f(g.width() - 1), 322, 26, 46, 4, colors[i], 6)
        s.text(cx, 540, String(g.size()) + " nodes, cycle rank " + String(rank(g)), 13, colors[i])
        s.text(cx, 558, String(len(fives[i])) + " new G5", 13, colors[i])
    s.text(450, 586, "Every root choice. Ring colour on G3: which G4 that root gives (equal colour, isomorphic result).", 13)
    s.dead_key(30, 610)
    save(s, "figures/space.svg", 900, 624)

    var t = Scene()
    var y = 58.0
    var wide = 0.0
    var across = 5
    t.text(14, 20, "All " + String(len(seen)) + " distinct G5, grouped by their G4 (left). Purple: merge nodes. Dashed: dead nodes. Arrows are birth arrows; names are left out.", 13, INK, "start")
    for i in range(len(kinds)):
        thumb(t, kinds[i], 14, y, 12, 24, 2.5, colors[i], 4)
        var from_x = 14 + 12 * f(kinds[i].width() - 1) + 8
        t.edge(from_x, y + 36, from_x + 30, y + 36, 0, colors[i], 1.6, 8)
        var x0 = 14 + 12 * 5 + 56.0
        var x = x0
        var tall = 0
        var on_line = 0
        for g in fives[i]:
            if on_line == across:
                x = x0
                y += 24 * f(tall) + 20
                tall = 0
                on_line = 0
            var p = Layout(x, y, 12, 24, 2.5)
            for e in range(len(g.tail)):
                edge(t, g, p, e, INK, 0.7, 4)
            for v in range(g.size()):
                var m = g.merge(v)
                node(t, g, p, v, PURPLE if m else INK, 2.0 if m else 1.0, False)
            x += 12 * f(g.width() - 1) + 40
            wide = max(wide, x)
            tall = max(tall, g.height())
            on_line += 1
        y += 24 * f(tall) + 44
    save(t, "figures/gallery.svg", Int(wide), Int(y))


def place(h: List[Step], k: Int, v: Int, mut xs: List[List[Float64]], mut slot: Float64):
    """A node sits over the middle of the nodes of the next graph in its column."""
    if k == 3:
        xs[k][v] = 80 + 62 * slot
        slot += 1
        return
    var total = 0.0
    var count = 0
    for c in range(h[k + 1].size()):
        if h[k + 1].column[c] == v:
            place(h, k + 1, c, xs, slot)
            total += xs[k + 1][c]
            count += 1
    xs[k][v] = total / f(count)


def causes() raises:
    """G1 to G4 placed by t = level + depth, which every cause precedes."""
    var h = history(strings("0", "00", "000"))
    var xs = List[List[Float64]]()
    for k in range(4):
        xs.append(List[Float64](length=h[k].size(), fill=0.0))
    # Order by the tree of projections: a node's children lie over it.
    var next_slot = 0.0

    place(h, 0, 0, xs, next_slot)
    var colors = [String(INK), BLUE, GREEN, ORANGE]
    var s = Scene()
    var y0 = 40.0
    var dy = 78.0

    def yy(k: Int, v: Int) {imm h, imm y0, imm dy} -> Float64:
        return y0 + dy * f(k + h[k].depth[v])

    for t in range(7):
        s.line(62, y0 + dy * f(t), 80 + 62 * next_slot, y0 + dy * f(t), INK, 0.8, "", 0.45)
        s.text(30, y0 + dy * f(t) + 4, "t = " + String(t), 13)
    for k in range(1, 4):
        for v in range(h[k].size()):
            var u = h[k].column[v]
            s.edge(xs[k - 1][u], yy(k - 1, u), xs[k][v], yy(k, v), NODE, colors[k], 1.5, 8)
        for e in range(len(h[k].tail)):
            var a = h[k].tail[e]
            var b = h[k].head[e]
            if h[k].depth[a] > h[k].depth[b]:
                a, b = b, a
            s.edge(xs[k][a], yy(k, a), xs[k][b], yy(k, b), NODE, INK, 1.1, 8, "5 4")
    for k in range(4):
        for v in range(h[k].size()):
            s.circle(xs[k][v], yy(k, v), NODE, colors[k], 2.2 if v == 0 else 1.3, "", not h[k].alive[v])
            s.label(xs[k][v], yy(k, v), h[k].label(v))
    var y = y0 + dy * 6 + 48
    for k in range(4):
        legend_ring(s, 62 + 90 * f(k), y, colors[k], 2, "G" + String(k + 1))
    legend_line(s, 430, y, INK, "projects to")
    legend_line(s, 560, y, INK, "edge within a graph", "5 4")
    s.text(62, y + 24, "Arrows here are causes, not birth arrows, and all point down. Rows are time t, the last entry of a label, not depth.", 13, INK, "start")
    s.dead_key(62, y + 48)
    save(s, "figures/causes.svg", Int(110 + 62 * next_slot), Int(y) + 60)


def glossary() raises:
    var s = Scene()
    var ys = [60.0, 140.0, 220.0]
    s.text(190, 24, "G with root r", 15)
    s.text(590, 24, "U(G, r)", 15)
    for d in range(3):
        s.text(20, ys[d] + 4, "depth " + String(d), 13, INK, "start")
    s.edge(190, 60, 140, 140, 9, INK, 1.2, 0)
    s.edge(190, 60, 240, 140, 9, INK, 1.2, 0)
    s.circle(190, 60, 9, INK, 1.4)
    s.circle(190, 60, 14, INK, 3.5)
    s.circle(140, 140, 9)
    s.circle(240, 140, 9)
    s.text(216, 58, "r", 14)
    s.text(120, 145, "a", 14)
    s.text(261, 145, "b", 14)
    s.edge(300, 140, 370, 140, 0, INK, 1.6, 10)
    s.text(335, 130, "U", 14)
    # Positions: copies in the middle, stays outside them.
    var px = [590.0, 510.0, 670.0, 780.0, 450.0, 590.0, 730.0]
    var pd = [0, 1, 1, 1, 2, 2, 2]
    var color = [String(ORANGE), ORANGE, ORANGE, INK, INK, BLUE, INK]
    var a = [0, 0, 0, 1, 2, 1, 2]
    var b = [1, 2, 3, 4, 6, 5, 5]
    for e in range(len(a)):
        var c = color[a[e]] == ORANGE and color[b[e]] == ORANGE
        s.edge(px[a[e]], ys[pd[a[e]]], px[b[e]], ys[pd[b[e]]], 9, ORANGE if c else INK, 2.2 if c else 1.2, 0)
    for v in range(7):
        # Only the copy is alive: a stay or an echo is where a lasso ends.
        s.circle(px[v], ys[pd[v]], 9, color[v], 2.2, "", color[v] != ORANGE)
    s.circle(590, 220, 15, PURPLE, 2)
    s.text(606, 56, "copy of r", 14, ORANGE, "start")
    s.text(494, 145, "copy of a", 14, ORANGE, "end")
    s.text(686, 145, "copy of b", 14, ORANGE, "start")
    s.text(796, 145, "stay of r", 14, INK, "start")
    s.text(450, 250, "stay of a", 14)
    s.text(590, 250, "echo of r", 14, BLUE)
    s.text(730, 250, "stay of b", 14)
    legend_ring(s, 30, 300, ORANGE, 2.2, "delay 0: copy")
    legend_ring(s, 180, 300, INK, 2.2, "delay 1: stay")
    legend_ring(s, 330, 300, BLUE, 2.2, "delay 2: echo")
    legend_ring(s, 480, 300, PURPLE, 2, "merge")
    legend_ring(s, 580, 300, INK, 3.5, "chosen root")
    s.text(30, 328, "Node colour shows delay, which this figure defines. G is not from a history, so no edge has a birth direction: no arrows.", 13, INK, "start")
    s.dead_key(30, 352)
    save(s, "figures/glossary.svg", 870, 366)


def lassos() raises:
    var s = Scene()
    var titles = strings("loop of 1 (stay)", "loop of 2 (step back)", "loop of 4 (a cycle)")
    var walk: List[List[String]] = [strings("r", "a", "a"), strings("r", "a", "r"), strings("r", "a", "b", "c", "r")]
    var tint = [String(INK), BLUE, BLUE]
    s.text(20, 100, "walk on G", 13, INK, "start")
    s.text(20, 250, "becomes", 13, INK, "start")
    for k in range(3):
        var x = 150 + 230 * f(k)
        s.text(x + 45, 24, titles[k], 14)
        for q in [[0, 0, 90, 0], [90, 0, 90, 90], [90, 90, 0, 90], [0, 90, 0, 0]]:
            s.line(x + f(q[0]), 55 + f(q[1]), x + f(q[2]), 55 + f(q[3]), INK, 1.0, "", 0.45)
        var vx = [x, x + 90, x + 90, x]
        var vy = [55.0, 55.0, 145.0, 145.0]
        var lx = [x - 24, x + 106, x + 106, x - 16]
        var ly = [44.0, 46.0, 162.0, 162.0]
        var names = strings("r", "a", "b", "c")
        for v in range(4):
            s.circle(vx[v], vy[v], 7)
            s.text(lx[v], ly[v], names[v], 14)
        s.circle(x, 55, 13, INK, 3)
        if k == 0:
            s.edge(x, 55, x + 90, 55, 10, INK, 2, 9)
            s.path("M" + num(x + 97) + " 51C" + num(x + 140) + " 28 " + num(x + 140) + " 92 " + num(x + 97) + " 60", INK, 2)
            s.head(x + 96, 59, -0.86, -0.5, INK, 9)
        elif k == 1:
            s.path("M" + num(x + 9) + " 50Q" + num(x + 45) + " 28 " + num(x + 81) + " 50", BLUE, 2)
            s.head(x + 83, 51, 0.86, 0.5, BLUE, 9)
            s.path("M" + num(x + 81) + " 60Q" + num(x + 45) + " 82 " + num(x + 9) + " 60", BLUE, 2)
            s.head(x + 7, 59, -0.86, -0.5, BLUE, 9)
        else:
            for v in range(4):
                s.edge(vx[v], vy[v], vx[(v + 1) % 4], vy[(v + 1) % 4], 10, BLUE, 2, 9)
        var n = len(walk[k])
        for d in range(n):
            var y = 210 + 52 * f(d)
            var last = d == n - 1
            var c = tint[k] if last else String(INK)
            if d > 0:
                s.edge(x + 20, y - 52, x + 20, y, 8, INK, 1.2, 8)
            # Each of these walks ends at a node that no path reaches.
            s.circle(x + 20, y, 8, c, 2.0 if last else 1.2, "", last)
            var label = "(" + walk[k][d] + ", " + String(d) + ")"
            if last:
                label += " stay" if k == 0 else " echo"
            s.text(x + 38, y + 5, label, 14, c, "start")
    s.text(20, 458, "Walk arrows are drawn curved where two would lie on one another.", 13, INK, "start")
    s.dead_key(20, 482, "dashed: the node where the lasso ends is dead, no path ends there")
    save(s, "figures/lasso.svg", 830, 496)


# The rule itself: every walk, then glue equal (end, depth).


struct Tree(Movable):
    """The tree of paths and lassos from vertex 0 of the square."""

    var end: List[Int]
    var depth: List[Int]
    var parent: List[Int]
    var x: List[Float64]
    var slot: Float64

    def __init__(out self):
        self.end = [0]
        self.depth = [0]
        self.parent = [-1]
        self.x = [0.0]
        self.slot = 0.0

    def grow(mut self, node: Int, used: Int):
        var v = self.end[node]
        var total = 0.0
        var count = 0
        # Stay, or step round the square.
        for step in [0, 1, 3]:
            var w = (v + step) % 4
            var child = len(self.end)
            self.end.append(w)
            self.depth.append(self.depth[node] + 1)
            self.parent.append(node)
            self.x.append(0.0)
            if (used >> w) & 1:
                self.x[child] = 40 + 37 * self.slot
                self.slot += 1
            else:
                self.grow(child, used | (1 << w))
            total += self.x[child]
            count += 1
        self.x[node] = total / f(count)


def repeats(t: Tree, node: Int) -> Bool:
    """Whether the walk to this node of the tree has just repeated a vertex."""
    var at = t.parent[node]
    while at >= 0:
        if t.end[at] == t.end[node]:
            return True
        at = t.parent[at]
    return False


def rule() raises:
    var names = strings("r", "a", "b", "c")
    var colors = [String(ORANGE), BLUE, PURPLE, GREEN]
    var t = Tree()
    t.grow(0, 1)
    var square = Graph(4)
    for v in range(4):
        square.add_edge(v, (v + 1) % 4)
    var u = unfold(square, 0)
    print("walks:", len(t.end), " nodes:", u.graph.size())

    var s = Scene()
    var y0 = 196.0
    var dy = 66.0
    s.text(20, 22, "1. Root a graph G.", 15, INK, "start", True)
    var gx = [110.0, 160.0, 110.0, 60.0]
    var gy = [52.0, 92.0, 132.0, 92.0]
    for v in range(4):
        var w = (v + 1) % 4
        s.edge(gx[v], gy[v], gx[w], gy[w], NODE, INK, 1.2, 0)
    for v in range(4):
        s.circle(gx[v], gy[v], NODE, colors[v], 2)
        s.text(gx[v], gy[v] + 4, names[v], 13, colors[v])
    s.circle(110, 52, 16, INK, 3)

    var mid = 40 + 37 * (t.slot - 1) / 2
    s.text(mid + 40, 162, "2. Grow every walk until it first repeats: " + String(len(t.end)) + " walks.", 15, INK, "middle", True)
    for i in range(1, len(t.end)):
        var p = t.parent[i]
        s.edge(t.x[p], y0 + dy * f(t.depth[p]), t.x[i], y0 + dy * f(t.depth[i]), 11, INK, 1.1, 7)
    for i in range(len(t.end)):
        var y = y0 + dy * f(t.depth[i])
        var lasso = repeats(t, i)
        s.circle(t.x[i], y, 11, colors[t.end[i]], 1.8, "", lasso)
        s.text(t.x[i], y + 4, names[t.end[i]], 13, colors[t.end[i]])

    var left = 40 + 37 * t.slot + 50
    s.edge(left - 34, y0 + 2 * dy, left + 4, y0 + 2 * dy, 0, INK, 2, 11)
    s.text(left - 14, y0 + 2 * dy - 14, "glue", 14)
    var ux = left + 46

    s.text(ux + 90, 162, "3. Merge equal (end, depth): " + String(u.graph.size()) + " nodes.", 15, INK, "middle", True)
    for a in range(u.graph.size()):
        for b in u.graph.adj[a]:
            if u.depth[b] == u.depth[a] + 1:
                s.edge(ux + 60 * f(u.vertex[a]), y0 + dy * f(u.depth[a]), ux + 60 * f(u.vertex[b]), y0 + dy * f(u.depth[b]), NODE, INK, 1.1, 0)
    for i in range(u.graph.size()):
        var x = ux + 60 * f(u.vertex[i])
        var y = y0 + dy * f(u.depth[i])
        s.circle(x, y, NODE, colors[u.vertex[i]], 2, "", not u.alive[i])
        s.text(x, y + 4, names[u.vertex[i]], 13, colors[u.vertex[i]])
    for d in range(5):
        s.text(ux + 222, y0 + dy * f(d) + 4, "depth " + String(d), 12, INK, "start")
    var y = y0 + 4 * dy + 46
    s.text(20, y, "Colour is the vertex of G where a walk ends, so equal circles in one row visibly become one. Orange does not mean the copy here.", 13, INK, "start")
    s.text(20, y + 20, "Columns on the right are vertices of G. Arrows in the tree point the way walks go; G has no birth order, so the glued graph has none.", 13, INK, "start")
    s.text(20, y + 40, "Gluing keeps it small: for G5 the walks number 1,901,900 and the nodes of G6 number 1189.", 13, INK, "start")
    s.dead_key(20, y + 60, "dashed: in the tree a lasso; after gluing a dead node, where only lassos end")
    save(s, "figures/rule.svg", Int(ux + 290), Int(y) + 74)


# Theorem D: the side of the lattice squares.


def lattice(mut s: Scene, x0: Float64, y0: Float64, u: Float64, m: Int, h: Int, opacity: Float64):
    """The edges of L(m, h): both diagonals of the grid, parity even."""
    var d = String("")
    for i in range(m):
        for y in range(h):
            var x = x0 + u * f(i)
            var top = y0 + u * f(y)
            if (i + y) % 2 == 0:
                d += "M" + num(x) + " " + num(top) + "l" + num(u) + " " + num(u)
            else:
                d += "M" + num(x) + " " + num(top + u) + "l" + num(u) + " " + num(-u)
    s.path(d, INK, 0.8, "", opacity)


def square_theorem() raises:
    var colors = [String(ORANGE), BLUE, PURPLE, GREEN]
    var u = 10.0
    var s = Scene()
    s.text(20, 24, "A long path in the old lattice is a side of the new one", 17, INK, "start", True)
    # Old lattice L(16, 8) with four teeth of full depth.
    var ox = 40.0
    var oy = 250.0
    lattice(s, ox, oy, u, 16, 8, 0.6)
    for k in range(4):
        var c = 4 * k
        var d = "M" + num(ox + u * f(c)) + " " + num(oy)
        for y in range(1, 8):
            d += "L" + num(ox + u * f(c + y % 2)) + " " + num(oy + u * f(y))
        d += "L" + num(ox + u * f(c + 2)) + " " + num(oy + u * 8)
        for j in range(7):
            var y = 7 - j
            d += "L" + num(ox + u * f(c + 2 + y % 2)) + " " + num(oy + u * f(y))
        d += "L" + num(ox + u * f(c + 4)) + " " + num(oy)
        s.path(d, colors[k], 2.6)
    s.text(ox + 80, oy - 36, "G contains a lattice", 14)
    s.text(ox + 80, oy - 18, "16 wide, 8 tall", 14)
    s.text(ox + 80, oy + 108, "one path through it,", 13)
    s.text(ox + 80, oy + 126, "4 teeth of 16 steps = 64", 13)
    s.edge(8, oy - 52, ox, oy, 4, INK, 1.6, 9)
    s.text(8, oy - 62, "any root r", 13, INK, "start")

    s.edge(222, oy + 40, 282, oy + 40, 0, INK, 2, 11)
    s.text(252, oy + 28, "U(·, r)", 14)

    var nx = 312.0
    var ny = 90.0
    lattice(s, nx, ny, u, 64, 32, 0.6)
    for k in range(4):
        s.line(nx + u * f(16 * k), ny, nx + u * f(16 * k + 16), ny, colors[k], 4)
        s.text(nx + u * f(16 * k + 8), ny - 10, "tooth " + String(k + 1) + ", straightened", 13, colors[k])
    s.text(nx + 320, ny - 32, "U(G, r) contains a lattice 64 wide and 32 tall, drawn to the same scale", 14)
    s.text(nx + 320, ny + 342, "columns: the 64 steps of the path · rows: depth, that is, path length from r", 13)

    var y = ny + 384
    s.text(20, y, "Why: each vertex of the path is reached by paths of many lengths, one node of U for each. The path's length grows with the lattice's area,", 13, INK, "start")
    s.text(20, y + 19, "so the side is squared at every step, whatever the root: x, x², x⁴, x⁸, … and log log |G_k| grows linearly in k.", 13, INK, "start")
    s.text(20, y + 38, "Schematic: the lemma also spends lattice on entering and on the lengths, and takes L(64x, 32x) to L(64x², 32x²). No arrows: a lattice has no root.", 13, INK, "start")
    save(s, "figures/growth/square.svg", 970, Int(y) + 52)


# The limit graph: a copy of itself, and the counts that double.


def limit_copy() raises:
    var root4 = 0
    var root5 = 0
    var small = limit_ball(4, root4)
    # One more unfolding of the ball of radius 4 is the ball of radius 5.
    var big = within(next_step(small, root4), 5)
    for v in range(big.size()):
        if big.column[v] == root4 and big.depth[v] == 1:
            root5 = v
    var copies = 0
    for v in range(big.size()):
        if big.copied[v]:
            copies += 1
    print("balls:", small.size(), big.size(), " copy:", copies)

    var s = Scene()
    var dx = 46.0
    var dy = rows(big, dx, NODE, 72)
    var y0 = 92.0
    var a = Layout(72, y0, dx, dy, NODE)
    var b = Layout(a.x0 + dx * f(small.width() - 1) + 100, y0, dx, dy, NODE)
    for d in range(6):
        s.text(14, y0 + dy * f(d) + 4, "depth " + String(d), 12, INK, "start")
    s.text(a.x0 + dx * f(small.width() - 1) / 2, 28, "radius 4: " + String(small.size()) + " nodes", 16, ORANGE)
    s.text(b.x0 + dx * f(big.width() - 1) / 2, 28, "radius 5: " + String(big.size()) + " nodes", 16)
    s.text(b.x0 + dx * f(big.width() - 1) / 2, 50, "column = the node of the left ball with that number", 13)
    for i in range(small.size()):
        s.text(b.x0 + dx * f(i), y0 - 22, String(i + 1), 12, ORANGE)
    for e in range(len(small.tail)):
        edge(s, small, a, e, ORANGE, 2.0, 8)
    for e in range(len(big.tail)):
        var c = big.is_copy_edge(e)
        edge(s, big, b, e, ORANGE if c else INK, 2.0 if c else 1.0, 8.0 if c else 7.0)
    for v in range(small.size()):
        node(s, small, a, v, ORANGE, 3.5 if v == root4 else 1.4, False)
        s.text(a.x(small, v), a.y(small, v) + 4, String(v + 1), 12, ORANGE)
    for v in range(big.size()):
        var c = big.copied[v]
        node(s, big, b, v, ORANGE if c else INK, 3.5 if v == root5 else 1.4, False)
        if c:
            # The copy of node i of the left ball is in column i.
            s.text(b.x(big, v), b.y(big, v) + 4, String(big.column[v] + 1), 12, ORANGE)
    var y = y0 + dy * 5 + 48
    legend_line(s, 72, y, ORANGE, "the ball of radius 4, and its copy inside the ball of radius 5")
    legend_ring(s, 500, y, INK, 3.5, "next root")
    s.dead_key(72, y + 24, "dashed: dead, only lassos end there (not because the ball is cut)")
    save(s, "figures/limit/copy.svg", Int(b.x0 + dx * f(big.width() - 1) + 40), Int(y) + 44)


def limit_doubling() raises:
    var ball = one_vertex()
    for r in range(1, 11):
        ball = next_ball(ball, r)
    # Once more, so that the last shell is complete.
    ball = next_ball(ball, 10)
    var counts = List[Int](length=11, fill=0)
    for v in range(ball.size()):
        counts[ball.depth[v]] += 1
    var s = Scene()
    var unit = 1.4
    s.text(20, 24, "Nodes at each depth of the limit graph", 16, INK, "start", True)
    for d in range(11):
        var y = 56 + 30 * f(d)
        var w = unit * f(counts[d])
        s.text(20, y + 4, "depth " + String(d), 12, INK, "start")
        var box = "M80 " + num(y - 8) + "h" + num(w) + "v16h" + num(-w) + "z"
        s.path(box, BLUE, 1.6)
        if d > 0:
            var twice = 80 + 2 * unit * f(counts[d - 1])
            s.line(twice, y - 13, twice, y + 13, ORANGE, 2.5)
        s.text(80 + max(w, 2 * unit * f(counts[max(d - 1, 0)])) + 12, y + 4, String(counts[d]), 13, INK, "start")
    var y = 56 + 30 * 11 + 12.0
    s.line(28, y - 12, 28, y + 2, ORANGE, 2.5)
    s.text(40, y, "twice the depth above: each bar ends close to it (the growth rate is exactly 2, proved)", 13, INK, "start")
    save(s, "figures/limit/doubling.svg", 720, Int(y) + 18)


# Section 6.1 of docs/limit.md: down one path, up its copy two steps ahead.


def uturn() raises:
    var d = 6
    var deep = 10

    def x(i: Int) -> Float64:
        return 190 + 62 * f(i - 4)

    def y(k: Int) -> Float64:
        return 140 + 44 * f(k - 6)

    var s = Scene()
    s.text(20, 24, "A longer path to the same node: go down the late copy, come back up the early one", 14, INK, "start")
    s.text(24, 58, "depth", 12)
    for i in range(4, deep + 1):
        s.text(x(i), 58, "q" + String(i), 12)
    for k in range(6, deep + 2):
        s.text(24, y(k) + 4, String(k))

    # The late copy is at (q(j - 2), j), the path itself at (q(j), j).
    s.text(x(4) - 70, y(6) - 58, "from ℓ, two steps late", 13, ORANGE)
    s.edge(x(4) - 62, y(6) - 46, x(4), y(6), 6, ORANGE, 2.2)
    for j in range(6, deep):
        s.edge(x(j - 2), y(j), x(j - 1), y(j + 1), 6, ORANGE, 2.2)
    s.edge(x(deep - 2), y(deep), x(deep - 1), y(deep + 1), 6, ORANGE, 2.2)
    s.edge(x(deep - 1), y(deep + 1), x(deep), y(deep), 6, BLUE, 2.2)
    for j in range(deep, d, -1):
        s.edge(x(j), y(j), x(j - 1), y(j - 1), 6, BLUE, 2.2)
    for j in range(6, deep + 1):
        s.circle(x(j - 2), y(j), 6, INK, 1.4)
        s.circle(x(j), y(j), 6, INK, 1.4)
    s.circle(x(deep - 1), y(deep + 1), 6, INK, 1.4)
    s.circle(x(d), y(d), 11, PURPLE, 2.5)
    s.text(x(d) + 16, y(d) + 4, "the target (q6, 6)", 13, PURPLE, "start")
    s.text(x(deep - 1) + 14, y(deep + 1) + 5, "turn", 13, INK, "start")

    var base = y(deep + 1) + 45
    s.text(20, base, "Orange is at (q(j−2), j), blue at (q(j), j): two columns apart at every depth, so they never meet.", 13, INK, "start")
    s.text(20, base + 20, "Turning deeper makes the path as long as you like, in steps of 2. Arrows: the way the path is walked.", 13, INK, "start")
    s.text(20, base + 40, "Nothing is dashed: which of these nodes are dead depends on the part of X not shown.", 13, INK, "start")
    save(s, "figures/limit/uturn.svg", 760, Int(base) + 54)


# Small figures of section 11.


def words_and_phi() raises:
    var h = history(strings("0", "00"))
    var s = Scene()
    var x = 110.0
    var roots = strings("0", "00", "000")
    for k in range(3):
        ref g = h[k]
        var p = Layout(x, 56, 80, 82, NODE)
        s.text(x + 40 * f(g.width() - 1), 22, "G" + String(k + 1), 15)
        for e in range(len(g.tail)):
            var c = k > 0 and g.is_copy_edge(e)
            edge(s, g, p, e, ORANGE if c else INK, 2.2 if c else 1.2, 9)
        for v in range(g.size()):
            var c = k > 0 and g.copied[v]
            node(s, g, p, v, ORANGE if c else INK, 3.5 if g.names[v] == roots[k] else 1.4, True)
        x += 80 * f(g.width() - 1) + 130
    for d in range(3):
        s.text(20, 60 + 82 * f(d), "depth " + String(d), 13, INK, "start")
    legend_line(s, 20, 268, ORANGE, "image of ι, the copy; π deletes the last entry")
    legend_ring(s, 500, 268, INK, 3.5, "next root")
    s.dead_key(20, 292)
    save(s, "figures/words.svg", 620, 308)

    var h2 = history(strings("0", "01"))
    var t = Scene()
    var a = Layout(90, 56, 90, 82, NODE)
    var b = Layout(330, 56, 90, 82, NODE)
    t.text(90, 22, "G2", 15)
    t.text(375, 22, "G3", 15)
    ref g2 = h2[1]
    ref g3 = h2[2]
    for e in range(len(g2.tail)):
        edge(t, g2, a, e, ORANGE, 2.2, 9)
    for e in range(len(g3.tail)):
        var p = g3.names[g3.tail[e]]
        var q = g3.names[g3.head[e]]
        var image = (p == "010" or p == "011") and (q == "010" or q == "011")
        edge(t, g3, b, e, ORANGE if image else INK, 2.2 if image else 1.2, 9)
    for v in range(g2.size()):
        node(t, g2, a, v, ORANGE, 3.5 if g2.names[v] == "01" else 1.4, True)
    for v in range(g3.size()):
        var image = g3.names[v] == "010" or g3.names[v] == "011"
        node(t, g3, b, v, ORANGE if image else INK, 3.5 if g3.names[v] == "011" else 1.4, True)
    for d in range(2):
        var from_ = g2.find(String("00") if d == 0 else String("01"))
        var to = g3.find(String("010") if d == 0 else String("011"))
        var y = a.y(g2, from_)
        t.path("M" + num(a.x(g2, from_) + 14) + " " + num(y) + "Q220 " + num(y + 34) + " " + num(b.x(g3, to) - 14) + " " + num(y), ORANGE, 1.2, "5 4")
        t.head(b.x(g3, to) - 13, y + 1, 0.9, -0.43, ORANGE, 8)
    t.text(220, 62, "Φ", 16, ORANGE)
    legend_line(t, 20, 268, ORANGE, "G2 and its image under Φ")
    legend_ring(t, 260, 268, INK, 3.5, "next root")
    t.dead_key(20, 292)
    save(t, "figures/phi.svg", 470, 308)


def letter_rule() raises:
    var s = Scene()
    s.text(20, 22, "Node [1,4,5] of G4 (depth word 0022): e = 2, ℓ = 6, M = 8", 14, INK, "start")
    s.text(20, 40, "Its column in G5 holds the nodes [1,4,5,4+d], at depth d.", 13, INK, "start")
    var h = history(strings("0", "00", "000", "0000"))
    var alive = List[Bool](length=9, fill=False)
    var nodes = 0
    for v in range(h[4].size()):
        if h[3].names[h[4].column[v]] == "0022":
            alive[h[4].depth[v]] = h[4].alive[v]
            nodes += 1
    if nodes != 7:
        raise Error("the column of 0022 should hold depths 2 to 8")
    for d in range(2, 9):
        var y = 80 + 52 * f(d - 2)
        var even = d % 2 == 0
        var c = BLUE if even else ORANGE
        s.text(20, y + 4, "depth " + String(d), 12, INK, "start")
        s.circle(180, y, NODE, c, 2, "", not alive[d])
        s.text(162, y + 4, "[1,4,5," + String(4 + d) + "]", 13, c, "end")
    s.text(200, 84, "from neighbours: e, e+2, … M", 13, BLUE, "start")
    s.text(200, 136, "by a stay: e+1, … ℓ+1", 13, ORANGE, "start")
    s.dead_key(20, 438, "dead in G5 of the history 0, 00, 000, 0000")
    save(s, "figures/letter_rule.svg", 420, 452)


def one_line() raises:
    """G3 with its path lengths D, and G4, for docs/notation.md."""
    var h = history(strings("0", "00"))
    h.append(next_step(h[2], h[2].find("000")))
    var s = Scene()
    var x = 62.0
    var titles = strings("G3, with D: the lengths of its paths", "G4")
    for k in range(2):
        ref g = h[k + 2]
        var p = Layout(x, 76, 100.0 if k == 0 else 104.0, 84, 8)
        s.text(x - 20, 24, titles[k], 14, INK, "start")
        # One column heading per vertex of the graph before.
        ref before = h[k + 1]
        for u in range(before.size()):
            s.text(x + p.dx * f(u), 48, before.label(u), 12)
        for e in range(len(g.tail)):
            var c = k == 1 and g.is_copy_edge(e)
            edge(s, g, p, e, ORANGE if c else INK, 2.0 if c else 1.4, 10)
        for v in range(g.size()):
            node(s, g, p, v, INK, 1.6, False)
            if g.depth[v] == 0:
                s.circle(p.x(g, v), p.y(g, v), p.r + 5, INK, 3)
            var left = g.names[v] == "002" or g.names[v] == "0002" or g.names[v] == "0113"
            var tx = p.x(g, v) + (-16.0 if left else 16.0)
            var anchor = String("end") if left else String("start")
            s.text(tx, p.y(g, v) - 4, g.label(v), 13, INK, anchor)
            if k == 0:
                # In G3 about its origin, D(v) holds one length: the depth.
                s.text(tx, p.y(g, v) + 13, "D = {" + String(g.depth[v]) + "}", 12, BLUE, anchor)
        x += 340.0
    for d in range(4):
        s.text(868, 80 + 84 * f(d), "depth " + String(d), 12, INK, "start")
    s.text(42, 370, "Edges of the next graph: ud to w(d+1), for every d ∈ D(u), with w equal or next to u.", 13, INK, "start")
    s.text(42, 392, "Arrows are birth arrows. Orange: the copy of G3. Thick ring: the root.", 13, INK, "start")
    s.dead_key(42, 414)
    save(s, "figures/notation/one-line.svg", 930, 428)


def stay_loop(mut s: Scene, x: Float64, y: Float64):
    """f(v) = v, drawn over a node of radius 10 at (x, y)."""
    var d = "M " + num(x - 4) + " " + num(y - 9)
    d += " C " + num(x - 16) + " " + num(y - 31) + " " + num(x + 16) + " " + num(y - 31)
    d += " " + num(x + 4) + " " + num(y - 9)
    s.path(d, PURPLE, 1.6)
    s.head(x + 4, y - 9, -0.48, 0.88, PURPLE, 7)


def orbits() raises:
    """The four functions on G2, their orbits from the root, and the union, G3;
    then two orbits that meet on a square. For docs/notation.md."""
    var s = Scene()
    s.text(20, 24, "1. The four functions f on G2", 14, INK, "start")
    s.text(20, 134, "2. The orbit of the root a, to its first repeat", 14, INK, "start")
    var names = strings("a", "b")
    for k in range(4):
        var x0 = 40.0 + 135.0 * f(k)
        var fa = 0 if k < 2 else 1
        var fb = 1 if k == 0 or k == 2 else 0
        var y = 84.0
        for v in range(2):
            var x = x0 + 56.0 * f(v)
            s.circle(x, y, 10, INK, 3.0 if v == 0 else 1.4)
            s.label(x, y, names[v], 10)
        if fa == 0:
            stay_loop(s, x0, y)
        else:
            s.edge(x0, y - 4, x0 + 56, y - 4, 10, PURPLE, 1.6, 7)
        if fb == 1:
            stay_loop(s, x0 + 56, y)
        else:
            s.edge(x0 + 56, y + 4, x0, y + 4, 10, PURPLE, 1.6, 7)
        # The orbit, on columns a and b with time running down.
        for v in range(2):
            s.text(x0 + 56.0 * f(v), 160, names[v], 12)
        var at = List[Int]()
        at.append(0)
        var seen = strings("", "")
        var u = 0
        while seen[u] == "":
            seen[u] = "x"
            u = fa if u == 0 else fb
            at.append(u)
        for t in range(len(at)):
            var x = x0 + 56.0 * f(at[t])
            var yt = 182.0 + 62.0 * f(t)
            var last = t == len(at) - 1
            s.circle(x, yt, 5, INK, 3.0 if t == 0 else 1.5, "", last)
            if t > 0:
                s.edge(x0 + 56.0 * f(at[t - 1]), yt - 62, x, yt, 5, PURPLE, 1.6, 7)
    for t in range(3):
        s.text(14, 186.0 + 62.0 * f(t), String(t), 11, INK, "start")
    s.text(8, 160, "time", 11, INK, "start")

    # The union of the orbits.
    s.text(590, 134, "3. Their union: U(G2, a) = G3", 14, INK, "start")
    var cols = strings("a", "b")
    for v in range(2):
        s.text(640 + 90.0 * f(v), 160, cols[v], 12)
    var ex = [640.0, 640.0, 730.0, 730.0, 640.0]
    var ey = [182.0, 244.0, 244.0, 306.0, 306.0]
    var dead = [False, True, False, True, True]
    # Birth arrows: from the earlier word (000 001 011 012 002) to the later.
    var tails = [0, 0, 2, 4]
    var heads = [1, 2, 3, 2]
    for e in range(4):
        var i = tails[e]
        var j = heads[e]
        s.edge(ex[i], ey[i], ex[j], ey[j], 5, INK, 1.5, 7)
    for i in range(5):
        s.circle(ex[i], ey[i], 5, INK, 3.0 if i == 0 else 1.5, "", dead[i])

    # Two pasts, one node.
    s.text(20, 368, "4. Merging: on a square, two orbits with different pasts meet", 14, INK, "start")
    var square = strings("a", "b", "c", "d")
    var sx = [40.0, 96.0, 96.0, 40.0]
    var sy = [412.0, 412.0, 468.0, 468.0]
    for v in range(4):
        var w = (v + 1) % 4
        s.edge(sx[v], sy[v], sx[w], sy[w], 10, INK, 1.2, 0)
    for v in range(4):
        s.circle(sx[v], sy[v], 10, INK, 3.0 if v == 0 else 1.4)
        s.label(sx[v], sy[v], square[v], 10)
    for v in range(4):
        s.text(200 + 60.0 * f(v), 398, square[v], 12)
    var colour = strings(PURPLE, GREEN)
    var through = [1, 3]
    for k in range(2):
        var mx = 200 + 60.0 * f(through[k])
        s.edge(200, 420, mx, 462, 5, colour[k], 1.6, 7)
        s.edge(mx, 462, 320, 504, 5, colour[k], 1.6, 7)
        s.circle(mx, 462, 5, INK, 1.5)
    s.circle(200, 420, 5, INK, 3)
    s.circle(320, 504, 5, INK, 1.5)
    s.text(420, 446, "A tree of walks keeps two copies of (c, 2), one for each past.", 13, INK, "start")
    s.text(420, 468, "U keeps one: the node is where an orbit has got to, not how.", 13, INK, "start")
    s.text(20, 544, "Purple and green: one step of f. In 3 the arrows are birth arrows. Thick ring: the root.", 13, INK, "start")
    s.dead_key(20, 568)
    save(s, "figures/notation/orbits.svg", 850, 582)


def main() raises:
    one_line()
    orbits()
    stationary()
    labelled_g4(False)
    labelled_g4(True)
    replay()
    settle()
    space_and_gallery()
    causes()
    glossary()
    lassos()
    rule()
    square_theorem()
    limit_copy()
    limit_doubling()
    uturn()
    words_and_phi()
    letter_rule()
