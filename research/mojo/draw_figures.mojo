"""Draws the figures of the notes.

Run from research/:

    mojo run -I mojo mojo/draw_figures.mojo

One function per figure, laid out by hand. This is not a general figure
generator. The conventions are in docs/conventions.md; a figure that departs
from one says why on the drawing.
"""

from std.math import sqrt, cos, sin, pi

from figures.svg import Svg, num, INK, ORANGE, BLUE, PURPLE, GREEN
from figures.history import Step, next_step, history
from unfolding.graph import Graph, unfold
from unfolding.symmetry import isomorphic
from unfolding.limit import Ball, one_vertex, next_ball, path_lengths_to, node_depths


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


def edge(mut s: Svg, g: Step, p: Layout, e: Int, color: String, width: Float64, arrow: Float64, dash: String = ""):
    var a = g.tail[e]
    var b = g.head[e]
    s.edge(p.x(g, a), p.y(g, a), p.x(g, b), p.y(g, b), p.r, color, width, arrow, dash)


def node(mut s: Svg, g: Step, p: Layout, v: Int, color: String, width: Float64, label: Bool):
    s.circle(p.x(g, v), p.y(g, v), p.r, color, width)
    if label:
        s.text(p.x(g, v), p.y(g, v) + 4, g.names[v], 12)


def legend_line(mut s: Svg, x: Float64, y: Float64, color: String, label: String, dash: String = ""):
    s.line(x, y - 4, x + 26, y - 4, color, 2.2, dash)
    s.text(x + 34, y, label, 13, INK, "start")


def legend_ring(mut s: Svg, x: Float64, y: Float64, color: String, width: Float64, label: String):
    s.circle(x + 8, y - 4, 8, color, width)
    s.text(x + 22, y, label, 13, INK, "start")


# The stationary history and its edge labels.


def stationary() raises:
    var h = history(strings("0", "00", "000"))
    var s = Svg()
    var x = 30.0
    for k in range(len(h)):
        ref g = h[k]
        var p = Layout(x, 62, 50, 70, 17)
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
    s.text(30, y + 24, "columns: vertices of the previous graph, colex order; depth runs down", 13, INK, "start")
    s.save("figures/stationary.svg", Int(x) - 37, Int(y) + 40)


def labelled_g4(signature: Bool) raises:
    var h = history(strings("0", "00", "000"))
    ref g = h[3]
    var s = Svg()
    var p = Layout(46, 40, 126, 104, 19)
    var colors = [String(INK), INK, BLUE, GREEN, PURPLE]
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        var k = g.common(e)
        var born = k + 1
        var label = String("")
        if signature:
            for i in range(1, len(g.words[a])):
                var d = g.words[b][i] - g.words[a][i]
                label += "0" if d == 0 else ("+" if d > 0 else "−")
        else:
            for i in range(k):
                label += String(g.words[a][i])
        # Labels sit part way along the edge, which is broken around them.
        var x1 = p.x(g, a)
        var y1 = p.y(g, a)
        var x2 = p.x(g, b)
        var y2 = p.y(g, b)
        var n = sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1))
        if x1 == x2:
            edge(s, g, p, e, colors[born], 1.8, 9)
            s.text(x1 + 6, y1 + (y2 - y1) * 0.7, label, 14, colors[born], "start", True)
            continue
        var mx = (x1 + x2) / 2
        var my = (y1 + y2) / 2
        var ux = (x2 - x1) / n
        var uy = (y2 - y1) / n
        var gap = 19.0
        s.line(x1 + ux * p.r, y1 + uy * p.r, mx - ux * gap, my - uy * gap, colors[born], 1.8)
        s.edge(mx + ux * (gap - p.r), my + uy * (gap - p.r), x2, y2, p.r, colors[born], 1.8, 9)
        s.text(mx, my + 5, label, 14, colors[born], "middle", True)
    for v in range(g.size()):
        node(s, g, p, v, INK, 3.5 if v == 0 else 1.2, True)
    var y = 40 + 4 * 104 + 8.0
    for k in range(2, 5):
        legend_line(s, 30 + f(k - 2) * 160, y, colors[k], "born in G" + String(k))
    legend_ring(s, 520, y, INK, 3.5, "next root")
    var w = Int(46 + 126 * f(g.width() - 1) + 50)
    s.save("figures/signature.svg" if signature else "figures/birth.svg", w, Int(y) + 16)


def replay() raises:
    """History 0, 00, 002: the copy, and the old graph rebuilt a second time."""
    var h = history(strings("0", "00", "002"))
    var s = Svg()
    var x = 30.0
    var roots = strings("0", "00", "002", "")
    # Edges of the replay: the unfolding of the old graph where the root sits.
    var tails: List[List[String]] = [strings(), strings(), strings("000"), strings("0020", "0020", "0111", "0022")]
    var heads: List[List[String]] = [strings(), strings(), strings("001"), strings("0021", "0111", "0112", "0111")]
    for k in range(len(h)):
        ref g = h[k]
        var p = Layout(x, 62, 50, 70, 17)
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
    s.save("figures/seq_002.svg", max(Int(x) - 37, 680), Int(y) + 16)


def settle() raises:
    var h = history(strings("0", "01", "011", "0111", "01111"))
    var s = Svg()
    var x = 30.0
    for k in range(1, len(h)):
        ref g = h[k]
        var p = Layout(x, 52, 25, 52, 6.5)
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
    var y = 52 + 6 * 52 + 40.0
    legend_line(s, 30, y, ORANGE, "settled: the same in every later graph")
    legend_ring(s, 320, y, INK, 3, "next root")
    s.text(440, y, "Only depths 0 to 5 are drawn; node labels are left out.", 13, INK, "start")
    s.save("figures/settle.svg", max(Int(x) - 20, 820), Int(y) + 16)


def thumb(mut s: Svg, g: Step, x: Float64, y: Float64, dx: Float64, dy: Float64, r: Float64, color: String, arrow: Float64):
    var p = Layout(x, y, dx, dy, r)
    for e in range(len(g.tail)):
        edge(s, g, p, e, INK, 0.9, arrow)
    for v in range(g.size()):
        node(s, g, p, v, color, 1.3, False)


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
    var s = Svg()
    var mid = 450.0
    thumb(s, h[0], mid, 30, 26, 30, 7, INK, 0)
    s.edge(mid, 30, mid, 80, 9, INK, 1.2, 8)
    thumb(s, h[1], mid, 80, 26, 30, 7, INK, 6)
    s.edge(mid, 112, mid, 160, 6, INK, 1.2, 8)
    thumb(s, g3, mid - 13, 162, 26, 34, 7, INK, 6)
    var p3 = Layout(mid - 13, 162, 26, 34, 7)
    for r in range(g3.size()):
        s.circle(p3.x(g3, r), p3.y(g3, r), 11, colors[kind_of[r]], 2.2)
    for k in range(1, 4):
        s.text(30, [0.0, 68.0, 200.0, 360.0][k], "G" + String(k + 1), 15)
    s.text(30, 34, "G1", 15)
    for i in range(len(kinds)):
        ref g = kinds[i]
        var cx = 150 + 210 * f(i)
        s.edge(mid + 30 * (f(i) - 1.5), 250, cx, 310, 4, colors[i], 1.6, 9)
        thumb(s, g, cx - 9.0 * f(g.width() - 1), 322, 18, 30, 5, colors[i], 5)
        s.text(cx, 510, String(g.size()) + " nodes, cycle rank " + String(rank(g)), 13, colors[i])
        s.text(cx, 528, String(len(fives[i])) + " new G5", 13, colors[i])
    s.text(450, 556, "Every root choice. Ring colour on G3: which G4 that root gives (equal colour, isomorphic result).", 13)
    s.save("figures/space.svg", 900, 570)

    var t = Svg()
    var y = 58.0
    var wide = 0.0
    t.text(14, 20, "All " + String(len(seen)) + " distinct G5, one row for each G4. Purple: merge nodes. Arrows and labels are left out so that they fit.", 13, INK, "start")
    for i in range(len(kinds)):
        var x = 14.0
        thumb(t, kinds[i], x, y, 6, 12, 2.2, colors[i], 0)
        x += 6 * f(kinds[i].width() - 1) + 20
        t.edge(x - 8, y + 24, x + 22, y + 24, 0, colors[i], 1.6, 8)
        x += 36
        var tall = 0
        for g in fives[i]:
            var p = Layout(x, y, 6.5, 12, 2.2)
            for e in range(len(g.tail)):
                edge(t, g, p, e, INK, 0.7, 0)
            for v in range(g.size()):
                var m = g.merge(v)
                node(t, g, p, v, PURPLE if m else INK, 2.2 if m else 1.0, False)
            x += 6.5 * f(g.width() - 1) + 22
            tall = max(tall, g.height())
        wide = max(wide, x)
        y += 12 * f(tall) + 22
    t.save("figures/gallery.svg", Int(wide), Int(y))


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
    var s = Svg()
    var y0 = 40.0
    var dy = 78.0

    def yy(k: Int, v: Int) {imm h, imm y0, imm dy} -> Float64:
        return y0 + dy * f(k + h[k].depth[v])

    for t in range(7):
        s.line(62, y0 + dy * f(t), 80 + 62 * next_slot, y0 + dy * f(t), INK, 0.8, "", 0.45)
        s.text(30, y0 + dy * f(t) + 4, "t = " + String(t + 1), 13)
    for k in range(1, 4):
        for v in range(h[k].size()):
            var u = h[k].column[v]
            s.edge(xs[k - 1][u], yy(k - 1, u), xs[k][v], yy(k, v), 17, colors[k], 1.5, 8)
        for e in range(len(h[k].tail)):
            var a = h[k].tail[e]
            var b = h[k].head[e]
            if h[k].depth[a] > h[k].depth[b]:
                a, b = b, a
            s.edge(xs[k][a], yy(k, a), xs[k][b], yy(k, b), 17, INK, 1.1, 8, "5 4")
    for k in range(4):
        for v in range(h[k].size()):
            s.circle(xs[k][v], yy(k, v), 17, colors[k], 2.2 if v == 0 else 1.3)
            s.text(xs[k][v], yy(k, v) + 4, h[k].names[v], 12)
    var y = y0 + dy * 6 + 48
    for k in range(4):
        legend_ring(s, 62 + 90 * f(k), y, colors[k], 2, "G" + String(k + 1))
    legend_line(s, 430, y, INK, "projects to")
    legend_line(s, 560, y, INK, "edge within a graph", "5 4")
    s.text(62, y + 24, "Arrows here are causes, not birth arrows, and all point down. Rows are t = level + depth, not depth.", 13, INK, "start")
    s.save("figures/causes.svg", Int(110 + 62 * next_slot), Int(y) + 36)


def glossary():
    var s = Svg()
    var ys = [60.0, 140.0, 220.0]
    s.text(190, 24, "G with root r", 15)
    s.text(590, 24, "U(G, r)", 15)
    for d in range(3):
        s.text(20, ys[d] + 4, "depth " + String(d), 13, INK, "start")
    s.edge(190, 60, 140, 140, 9, INK, 1.2, 8)
    s.edge(190, 60, 240, 140, 9, INK, 1.2, 8)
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
        s.edge(px[a[e]], ys[pd[a[e]]], px[b[e]], ys[pd[b[e]]], 9, ORANGE if c else INK, 2.2 if c else 1.2, 8)
    for v in range(7):
        s.circle(px[v], ys[pd[v]], 9, color[v], 2.2)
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
    s.text(30, 328, "Node colour shows delay, which this figure defines. G is not from a history, so arrows run the way U makes them: down.", 13, INK, "start")
    try:
        s.save("figures/glossary.svg", 870, 342)
    except e:
        print(e)


def lassos():
    var s = Svg()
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
            s.circle(x + 20, y, 8, c, 2.0 if last else 1.2)
            var label = "(" + walk[k][d] + ", " + String(d) + ")"
            if last:
                label += " stay" if k == 0 else " echo"
            s.text(x + 38, y + 5, label, 14, c, "start")
    s.text(20, 458, "Walk arrows are drawn curved where two would lie on one another.", 13, INK, "start")
    try:
        s.save("figures/lasso.svg", 830, 472)
    except e:
        print(e)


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

    var s = Svg()
    var y0 = 196.0
    var dy = 66.0
    s.text(20, 22, "1. Root a graph G.", 15, INK, "start", True)
    var gx = [110.0, 160.0, 110.0, 60.0]
    var gy = [52.0, 92.0, 132.0, 92.0]
    for v in range(4):
        var w = (v + 1) % 4
        s.edge(gx[v], gy[v], gx[w], gy[w], 12, INK, 1.2, 0)
    for v in range(4):
        s.circle(gx[v], gy[v], 12, colors[v], 2)
        s.text(gx[v], gy[v] + 4, names[v], 13, colors[v])
    s.circle(110, 52, 17, INK, 3)

    var mid = 40 + 37 * (t.slot - 1) / 2
    s.text(mid + 40, 162, "2. Grow every walk until it first repeats: " + String(len(t.end)) + " walks.", 15, INK, "middle", True)
    for i in range(1, len(t.end)):
        var p = t.parent[i]
        s.edge(t.x[p], y0 + dy * f(t.depth[p]), t.x[i], y0 + dy * f(t.depth[i]), 11, INK, 1.1, 7)
    for i in range(len(t.end)):
        var y = y0 + dy * f(t.depth[i])
        s.circle(t.x[i], y, 11, colors[t.end[i]], 1.8)
        s.text(t.x[i], y + 4, names[t.end[i]], 13, colors[t.end[i]])

    var left = 40 + 37 * t.slot + 50
    s.edge(left - 34, y0 + 2 * dy, left + 4, y0 + 2 * dy, 0, INK, 2, 11)
    s.text(left - 14, y0 + 2 * dy - 14, "glue", 14)
    var ux = left + 46

    s.text(ux + 90, 162, "3. Merge equal (end, depth): " + String(u.graph.size()) + " nodes.", 15, INK, "middle", True)
    for a in range(u.graph.size()):
        for b in u.graph.adj[a]:
            if u.depth[b] == u.depth[a] + 1:
                s.edge(ux + 60 * f(u.vertex[a]), y0 + dy * f(u.depth[a]), ux + 60 * f(u.vertex[b]), y0 + dy * f(u.depth[b]), 13, INK, 1.1, 8)
    for i in range(u.graph.size()):
        var x = ux + 60 * f(u.vertex[i])
        var y = y0 + dy * f(u.depth[i])
        s.circle(x, y, 13, colors[u.vertex[i]], 2)
        s.text(x, y + 4, names[u.vertex[i]], 13, colors[u.vertex[i]])
    for d in range(5):
        s.text(ux + 222, y0 + dy * f(d) + 4, "depth " + String(d), 12, INK, "start")
    var y = y0 + 4 * dy + 46
    s.text(20, y, "Colour is the vertex of G where a walk ends (orange here does not mean the copy), so that equal circles in one row visibly become one. Columns on the right: vertices of G.", 13, INK, "start")
    s.text(20, y + 20, "Arrows point the way walks go. Gluing keeps it small: for G5 the walks number 1,901,900 and the nodes of G6 number 1189.", 13, INK, "start")
    s.save("figures/rule.svg", Int(ux + 290), Int(y) + 34)


# Theorem D: the side of the lattice squares.


def lattice(mut s: Svg, x0: Float64, y0: Float64, u: Float64, m: Int, h: Int, opacity: Float64):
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


def square_theorem():
    var colors = [String(ORANGE), BLUE, PURPLE, GREEN]
    var u = 10.0
    var s = Svg()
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
    try:
        s.save("figures/growth/square.svg", 970, Int(y) + 52)
    except e:
        print(e)


# The limit graph, one ring for each depth.


def limit_rings() raises:
    var radius = 8
    var prev = one_vertex()
    for r in range(1, radius):
        prev = next_ball(prev, r)
    # Stage once more at radius 7 so that its last shell is complete.
    prev = next_ball(prev, radius - 1)
    var ball = next_ball(prev, radius)
    var n = ball.size()

    # A node (v, d) is in the copy when d is the distance of v from the root.
    var nodes = node_depths(prev, path_lengths_to(prev, radius - 1))
    var copy = List[Bool]()
    for d in range(radius + 1):
        for v in range(prev.size()):
            if (nodes[v] >> UInt64(d)) & 1:
                var dist = 0 if v == prev.root else prev.depth[v] + 1
                copy.append(d == dist)

    var parent = List[Int](length=n, fill=-1)
    var leaves = List[Int](length=n, fill=0)
    var counts = List[Int](length=radius + 1, fill=0)
    var copies = 0
    for v in range(n):
        counts[ball.depth[v]] += 1
        if copy[v]:
            copies += 1
        for i in range(ball.start[v], ball.start[v + 1]):
            var w = Int(ball.adj[i])
            if ball.depth[w] == ball.depth[v] - 1 and parent[v] < 0:
                parent[v] = w
    for j in range(n):
        var v = n - 1 - j
        if leaves[v] == 0:
            leaves[v] = 1
        if parent[v] >= 0:
            leaves[parent[v]] += leaves[v]
    print("ball of radius", radius, ":", n, " copy:", copies)

    # Angle: each subtree gets a share by its leaves, leaving a wedge for labels.
    var start = List[Float64](length=n, fill=0.0)
    var used = List[Float64](length=n, fill=0.0)
    var angle = List[Float64](length=n, fill=0.0)
    var wedge = 0.34
    var full = 2 * pi - wedge
    start[0] = -pi / 2 + wedge / 2
    for v in range(n):
        var span = full * f(leaves[v]) / f(leaves[0])
        if v > 0:
            var p = parent[v]
            start[v] = start[p] + used[p]
            used[p] += span
        angle[v] = start[v] + span / 2

    var cx = 500.0
    var cy = 512.0
    var ring = 56.0
    var x = List[Float64]()
    var y = List[Float64]()
    for v in range(n):
        x.append(cx + ring * f(ball.depth[v]) * cos(angle[v]))
        y.append(cy + ring * f(ball.depth[v]) * sin(angle[v]))

    var s = Svg()
    for d in range(1, radius + 1):
        s.circle(cx, cy, ring * f(d), INK, 0.6, "2 5")
    for v in range(n):
        for i in range(ball.start[v], ball.start[v + 1]):
            var w = Int(ball.adj[i])
            if ball.depth[w] != ball.depth[v] + 1:
                continue
            var c = copy[v] and copy[w]
            var tree = parent[w] == v
            var width = 1.8 if c else 1.0
            var opacity = 1.0 if tree else 0.18
            s.edge(x[v], y[v], x[w], y[w], 4.2, ORANGE if c else INK, width, 6.0 if tree else 0.0, "", opacity)
    for v in range(n):
        s.circle(x[v], y[v], 4.2, ORANGE if copy[v] else INK, 1.4)
    s.circle(x[ball.root], y[ball.root], 9, INK, 3)
    for d in range(radius + 1):
        s.text(cx + (14.0 if d == 1 else 0.0), cy - ring * f(d) + (-9.0 if d == 0 else 5.0), String(counts[d]), 14, INK, "middle", True)
    s.text(cx, cy - ring * f(radius) - 18, "nodes at each depth", 13)
    var base = cy + ring * f(radius) + 30
    legend_line(s, 40, base, ORANGE, "a copy of the whole ball of radius 7: " + String(copies) + " of " + String(n) + " nodes")
    legend_ring(s, 520, base, INK, 3, "next root")
    s.text(40, base + 24, "It holds a copy of itself one step behind, and each ring is about twice the last (growth rate 2, proved).", 14, INK, "start")
    s.text(40, base + 44, "Depth is the distance from the centre, not downward: a radial tree layout, not columns, and not canonical.", 13, INK, "start")
    s.text(40, base + 62, "Arrows point away from the centre, not by birth. Faint edges are those left out of the drawn tree.", 13, INK, "start")
    s.save("figures/limit/rings.svg", 1000, Int(base) + 76)


# Section 6.1 of docs/limit.md: down one path, up its copy two steps ahead.


def uturn() raises:
    var d = 6
    var deep = 10

    def x(i: Int) -> Float64:
        return 190 + 62 * f(i - 4)

    def y(k: Int) -> Float64:
        return 140 + 44 * f(k - 6)

    var s = Svg()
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
    s.text(20, base + 20, "Turning deeper makes the path as long as you like, in steps of 2.", 13, INK, "start")
    s.save("figures/limit/uturn.svg", 760, Int(base) + 34)


# Small figures of section 11.


def words_and_phi() raises:
    var h = history(strings("0", "00"))
    var s = Svg()
    var x = 110.0
    var roots = strings("0", "00", "000")
    for k in range(3):
        ref g = h[k]
        var p = Layout(x, 56, 80, 82, 21)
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
    legend_line(s, 20, 268, ORANGE, "image of ι, the copy (last letter repeated); π deletes the last letter")
    legend_ring(s, 500, 268, INK, 3.5, "next root")
    s.save("figures/words.svg", 620, 284)

    var h2 = history(strings("0", "01"))
    var t = Svg()
    var a = Layout(90, 56, 90, 82, 21)
    var b = Layout(330, 56, 90, 82, 21)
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
        t.path("M" + num(a.x(g2, from_) + 24) + " " + num(y) + "Q220 " + num(y + 34) + " " + num(b.x(g3, to) - 24) + " " + num(y), ORANGE, 1.2, "5 4")
        t.head(b.x(g3, to) - 23, y + 1, 0.9, -0.43, ORANGE, 8)
    t.text(220, 62, "Φ", 16, ORANGE)
    legend_line(t, 20, 268, ORANGE, "G2 and its image under Φ")
    legend_ring(t, 260, 268, INK, 3.5, "next root")
    t.save("figures/phi.svg", 470, 284)


def letter_rule():
    var s = Svg()
    s.text(20, 24, "Node 0022 of G4: e = 2, ℓ = 6, M = 8. Each circle d is the node 0022d of G5.", 14, INK, "start")
    for d in range(2, 9):
        var x = 250 + 76 * f(d - 2)
        var y = 70.0 if d % 2 == 0 else 130.0
        var c = BLUE if d % 2 == 0 else ORANGE
        s.circle(x, y, 18, c, 2)
        s.text(x, y + 5, String(d), 14, c)
    s.text(20, 75, "from neighbours: e, e+2 … M", 13, BLUE, "start")
    s.text(20, 135, "by a stay: e+1 … ℓ+1", 13, ORANGE, "start")
    s.text(20, 176, "Across is depth, to line up the two kinds: this is one column of a drawing of G5, laid on its side.", 13, INK, "start")
    try:
        s.save("figures/letter_rule.svg", 740, 192)
    except e:
        print(e)


def main() raises:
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
    limit_rings()
    uturn()
    words_and_phi()
    letter_rule()
