"""The causal graph, and the causal graph over the walks (docs/causal.md, section 1).

Down is causal time and colour says which G_k. History by history, across is the
vertex of the graph below, and each graph has its own band. With every history
merged, across is that of the total unfolding (draw_total.mojo).

Run from research/: mojo run -I mojo mojo/draw_events.mojo
"""

from std.math import sqrt

from figures.scene import Scene, INK, BLUE, GREEN, ORANGE, PURPLE
from figures.render import save
from figures.total_layout import layout
from unfolding.causal import Causal
from unfolding.total import total_unfolding, list_text

comptime SLOT = 58.0
comptime TICK = 100.0
comptime R = 18.0
comptime HALF = 22.0
comptime TOP = 110.0


def colour(level: Int) -> String:
    var all: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    return all[(level - 1) % len(all)]


def root_time(q: Causal, g: Int) -> Int:
    return q.graphs[q.parent[g]].time(q.root[g]) + 1


def order(q: Causal, g: Int, mut out: List[Int]):
    """Appends g, then what was unfolded from it, the latest root nearest: a jump then
    passes above every graph between its two ends."""
    out.append(g)
    var kids = List[Int]()
    for c in range(len(q.graphs)):
        if q.parent[c] == g:
            var at = len(kids)
            while at > 0 and root_time(q, kids[at - 1]) < root_time(q, c):
                at -= 1
            kids.insert(at, c)
    for c in kids:
        order(q, c, out)


struct Layout(Movable):
    var left: List[Float64]
    """The x of column 0 of each graph."""
    var width: Float64
    var bottom: Float64
    var slot: Float64
    """The distance between columns."""

    def __init__(out self, q: Causal, slot: Float64 = SLOT):
        self.slot = slot
        var across = List[Int]()
        order(q, 0, across)
        self.left = List[Float64](length=len(q.graphs), fill=0.0)
        var x = 90.0
        var last = 0
        for g in across:
            self.left[g] = x
            x += slot * Float64(q.graphs[g].width()) + 22
            for v in range(q.graphs[g].size()):
                last = max(last, q.graphs[g].time(v))
        self.width = x
        self.bottom = TOP + TICK * Float64(last)

    def x(self, q: Causal, g: Int, v: Int) -> Float64:
        return self.left[g] + self.slot * Float64(q.graphs[g].column[v])

    def y(self, q: Causal, g: Int, v: Int) -> Float64:
        return TOP + TICK * Float64(q.graphs[g].time(v))


def frame(mut s: Scene, q: Causal, at: Layout, title: String):
    s.text(20, 28, title, 17, INK, "start", True)
    for t in range(Int((at.bottom - TOP) / TICK) + 1):
        var y = TOP + TICK * Float64(t)
        s.line(52, y, at.width - 20, y, INK, 0.6, "1 5", 0.3)
        s.text(14, y + 4, "t = " + String(t), 12, INK, "start")
    for g in range(len(q.graphs)):
        var middle = at.left[g] + at.slot * Float64(q.graphs[g].width() - 1) / 2
        s.text(middle, TOP + TICK * Float64(root_time(q, g) if g else 0) - 34, "G" + String(q.level[g]), 14, colour(q.level[g]), "middle", True)


def key(mut s: Scene, q: Causal, at: Layout, notes: List[String]) -> Float64:
    var y = at.bottom + 60
    var levels = 0
    for k in q.level:
        levels = max(levels, k)
    var x = 20.0
    for k in range(1, levels + 1):
        s.line(x, y, x + 28, y, colour(k), 2.4)
        s.text(x + 36, y + 4, "G" + String(k), 13, colour(k), "start")
        x += 90
    for i in range(len(notes)):
        s.text(20, y + 26 + 20 * Float64(i), notes[i], 13, INK, "start")
    return y + 26 + 20 * Float64(len(notes))


def between(mut s: Scene, x1: Float64, y1: Float64, x2: Float64, y2: Float64, r1: Float64, r2: Float64, color: String, width: Float64, dash: String, arrow: Float64 = 7.0):
    var dx = x2 - x1
    var dy = y2 - y1
    var n = sqrt(dx * dx + dy * dy)
    s.edge(x1 + dx * r1 / n, y1 + dy * r1 / n, x2 - dx * r2 / n, y2 - dy * r2 / n, 0, color, width, arrow, dash)


# ------------------------------------------------------ walks and causes


def ends(q: Causal, at: Layout, i: Int, part: Float64, mut x: Float64, mut y: Float64):
    """A point on the drawn edge of event i."""
    ref e = q.events[i]
    var g = q.parent[e.graph] if e.jump else e.graph
    var x1 = at.x(q, g, e.tail)
    var y1 = at.y(q, g, e.tail)
    x = x1 + part * (at.x(q, e.graph, e.head) - x1)
    y = y1 + part * (at.y(q, e.graph, e.head) - y1)


def walks(q: Causal, path: String) raises:
    var at = Layout(q)
    var s = Scene()
    frame(s, q, at, "Walks and their causes")
    var must = q.before()
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var g = q.parent[e.graph] if e.jump else e.graph
        between(s, at.x(q, g, e.tail), at.y(q, g, e.tail), at.x(q, e.graph, e.head), at.y(q, e.graph, e.head), R, R, colour(e.level), 1.6, "7 4" if e.jump else "")
    for i in range(1, len(q.events)):
        var w = q.events[i].walked
        if w < 0 or q.walked_is_implied(i, must):
            continue
        var x1 = 0.0
        var y1 = 0.0
        var x2 = 0.0
        var y2 = 0.0
        ends(q, at, w, 0.5, x1, y1)
        ends(q, at, i, 0.5, x2, y2)
        var color = colour(q.events[w].level)
        between(s, x1, y1, x2, y2, 4, 4, color, 1.3, "2 3")
        s.circle(x1, y1, 3, color, 2.4)
        s.circle(x2, y2, 3, color, 2.4)
    for g in range(len(q.graphs)):
        ref graph = q.graphs[g]
        for v in range(graph.size()):
            s.circle(at.x(q, g, v), at.y(q, g, v), R, colour(q.level[g]), 1.4, "", not graph.alive[v])
            s.label(at.x(q, g, v), at.y(q, g, v), graph.label(v).replace(" ", ""), R)
    var notes: List[String] = [
        "Solid: a step of a walk, and the edge it makes. Dashed: a jump. Arrows point later in time.",
        "Dotted, dot to dot: a step needs the edge it walks, made in the graph before (colour of that graph).",
        "A step also needs the walk to its tip, which is the path above it. Causes already implied are not drawn.",
        "Dashed circle: the walk ended there.",
    ]
    var height = key(s, q, at, notes)
    save(s, path, Int(max(at.width, 820.0)), Int(height))


# ------------------------------------------------------------ causes alone


def box(mut s: Scene, x: Float64, y: Float64, from_: String, to: String, color: String, jump: Bool):
    """An event [x][y]."""
    var l = x - HALF
    var r = x + HALF
    var t = y - HALF
    var b = y + HALF
    s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), color, 1.5, "7 4" if jump else "")
    var short_from = from_.replace(" ", "")
    var short_to = to.replace(" ", "")
    var size = 10 if max(short_from.byte_length(), short_to.byte_length()) < 8 else 8
    s.text(x, y - 3, short_from, size, color)
    s.text(x, y + 11, short_to, size, color)


def join(mut s: Scene, x1: Float64, y1: Float64, x2: Float64, y2: Float64, color: String, width: Float64, dash: String):
    """An arrow from the side of one box to the side of another."""
    var dx = x2 - x1
    var dy = y2 - y1
    var f = HALF / max(abs(dx), abs(dy))
    s.edge(x1 + dx * f, y1 + dy * f, x2 - dx * f, y2 - dy * f, 0, color, width, 7.0, dash)


def causes(q: Causal, path: String) raises:
    # wide enough for two events that make one node to stand side by side
    var at = Layout(q, 2 * SLOT - 16)
    var s = Scene()
    frame(s, q, at, "Causal graph: one box per event, at the node it makes")
    var must = q.before()
    var x = List[Float64]()
    var y = List[Float64]()
    for i in range(len(q.events)):
        ref e = q.events[i]
        var same = 0
        var mine = 0
        for j in range(len(q.events)):
            if q.events[j].graph == e.graph and q.events[j].head == e.head:
                mine += Int(j < i)
                same += 1
        x.append(at.x(q, e.graph, e.head) + (2 * HALF + 4) * (Float64(mine) - Float64(same - 1) / 2))
        y.append(at.y(q, e.graph, e.head))

    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var tips = q.tips(i)
        for f in tips:
            var dash = String("7 4") if e.jump else String("")
            join(s, x[f], y[f], x[i], y[i], colour(e.level), 1.6, "2 2" if len(tips) > 1 else dash)
        if e.walked >= 0 and not q.walked_is_implied(i, must):
            var w = e.walked
            join(s, x[w], y[w], x[i], y[i], colour(q.events[w].level), 1.3, "2 3")
    for i in range(len(q.events)):
        ref e = q.events[i]
        var names = q.names(i)
        box(s, x[i], y[i], names[0], names[1], colour(e.level), e.jump)
    var notes: List[String] = [
        "Box: the event [x][y], coloured by the graph whose edge it is. Dashed box and arrow: a jump.",
        "Solid arrow: the walk had to be at x. Dotted: the edge walked had to exist (colour of its graph).",
        "An arrow that another already implies is not drawn.",
    ]
    var height = key(s, q, at, notes)
    save(s, path, Int(max(at.width, 820.0)), Int(height))


# ---------------------------------------------------- every history, merged


def apart(mut x: List[Float64], y: List[Float64], gap: Float64) -> Float64:
    """Moves boxes of one row to the right until none are closer than `gap`,
    keeping their order. Returns the rightmost place."""
    var order = List[Int]()
    for c in range(len(x)):
        var at = len(order)
        while at > 0 and x[order[at - 1]] > x[c]:
            at -= 1
        order.insert(at, c)
    var right = 0.0
    var done = List[Int]()
    for c in order:
        for d in done:
            if y[d] == y[c]:
                x[c] = max(x[c], x[d] + gap)
        done.append(c)
        right = max(right, x[c])
    return right


def merged(q: Causal, path: String) raises:
    """One box per class of events, where the total unfolding has the node made."""
    var levels = total_unfolding(4)
    var place = layout(levels, 4, 90.0, 170.0, 190.0)
    var of = q.classes()
    var member = List[Int]()  # one event of each class
    for i in range(len(q.events)):
        if of[i] == len(member):
            member.append(i)
    var n = len(member)

    var head = List[String]()
    var x = List[Float64](length=n, fill=0.0)
    var y = List[Float64](length=n, fill=0.0)
    var last = 0
    for c in range(n):
        ref e = q.events[member[c]]
        head.append(q.names(member[c])[1])
        last = max(last, q.graphs[e.graph].time(e.head))
    for c in range(n):
        ref e = q.events[member[c]]
        ref level = levels[e.level - 1]
        var at = -1
        for a in range(level.size()):
            if list_text(level.words[a]) == head[c]:
                at = a
        x[c] = place.x[e.level - 1][at]
        y[c] = TOP + TICK * Float64(q.graphs[e.graph].time(e.head))
    var right = apart(x, y, 2 * HALF + 6)

    var tips = List[List[Int]](length=n, fill=List[Int]())
    var walked = List[Int](length=n, fill=-1)
    var implied = List[Bool](length=n, fill=True)
    var must = q.before()
    for i in range(len(q.events)):
        var c = of[i]
        for f in q.tips(i):
            if of[f] not in tips[c]:
                tips[c].append(of[f])
        if q.events[i].walked >= 0:
            walked[c] = of[q.events[i].walked]
            implied[c] = implied[c] and q.walked_is_implied(i, must)

    var s = Scene()
    var width = max(place.end - 90, right + 60)
    var bottom = TOP + TICK * Float64(last)
    s.text(20, 28, "Causal graph of every history to G4, merged. Down is time.", 17, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + TICK * Float64(t)
        s.line(52, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(14, at + 4, "t = " + String(t), 12, INK, "start")
    for k in range(4):
        s.text(place.heads[k], 60, "G" + String(k + 1), 14, colour(k + 1), "middle", True)
    for c in range(n):
        ref e = q.events[member[c]]
        var dash = String("2 2") if len(tips[c]) > 1 else String("7 4" if e.jump else "")
        for f in tips[c]:
            join(s, x[f], y[f], x[c], y[c], colour(e.level), 1.3, dash)
        var w = walked[c]
        if w >= 0 and not implied[c]:
            join(s, x[w], y[w], x[c], y[c], colour(q.events[member[w]].level), 1.0, "2 3")
    for c in range(n):
        ref e = q.events[member[c]]
        box(s, x[c], y[c], q.names(member[c])[0], head[c], colour(e.level), e.jump)
    var foot = bottom + 60
    var notes: List[String] = [
        "Box: an event [x][y], near the place of y in the total unfolding, coloured by the G_k whose edge it is. Dashed: a jump.",
        "Solid arrow: the walk had to be at x; where finely dashed ones share a box, one of them is enough.",
        "Dotted: the edge walked had to exist (colour of its graph). An arrow that another already implies is not drawn.",
        "Two boxes with one label differ in what can happen next, or in the edge they walk.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width, 900.0)), Int(foot + 90))


def main() raises:
    # one history: the root of G1, then the origin of each graph
    var one = Causal()
    var g = 0
    for name in ["0", "00", "000"]:
        g = one.unfold(g, one.graphs[g].find(name))
    walks(one, "figures/causal/walks-history.svg")
    causes(one, "figures/causal/events-history.svg")
    var all = Causal()
    all.every(4)
    walks(all, "figures/causal/walks-all.svg")
    merged(all, "figures/causal/events-merged.svg")
