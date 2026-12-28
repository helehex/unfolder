"""Two random walks, every open move equally likely, up to G4, on the three
structures of their own histories, unmerged: the graphs, the causal graph, and
the causal graph with its nodes (multiway causal graph).

    mojo run -I mojo mojo/draw_pair.mojo [seed seed]

The default second seed is the first after 1 whose walk steps back in time.
"""

from std.math import sqrt
from std.random import seed
from std.sys import argv

from figures.events_layout import Layout, TOP
from figures.labels import Labeller
from figures.render import save
from figures.scene import Scene, INK, BLUE, ORANGE
from figures.total_layout import born_back
from unfolding.causal import Causal
from unfolding.lazy import walk_within
from unfolding.total import list_text

comptime LEVELS = 4
comptime R = 18.0
comptime HALF = 22.0


struct Walks(Movable):
    var events: List[List[Int]]
    """The events each walk takes."""
    var colour: List[String]

    def __init__(out self, var events: List[List[Int]]):
        self.events = events^
        self.colour = [String(ORANGE), String(BLUE)]

    def takers(self, event: Int) -> List[Int]:
        """The walks that take this event."""
        var out = List[Int]()
        for w in range(len(self.events)):
            if event in self.events[w]:
                out.append(w)
        return out^

    def steps(self, w: Int, event: Int) -> String:
        """The step numbers at which walk w takes the event."""
        var out = String()
        for i in range(len(self.events[w])):
            if self.events[w][i] == event:
                out += String("," if out.byte_length() else "", i + 1)
        return out

    def numbers(self, mut s: Scene, event: Int, x: Float64, y: Float64, half: Float64):
        """Step numbers beside the event: the first walk left, the second right."""
        for w in self.takers(event):
            var side = -1.0 if w == 0 else 1.0
            s.text(x + side * (half + 4), y + 4, self.steps(w, event), 13, self.colour[w], "end" if w == 0 else "start", True)

    def visited(self, q: Causal, g: Int, v: Int) -> List[Int]:
        var out = List[Int]()
        for w in range(len(self.events)):
            for e in self.events[w]:
                ref event = q.events[e]
                var from_ = q.parent[event.graph] if event.jump else event.graph
                if (event.graph == g and event.head == v or from_ == g and event.tail == v) and w not in out:
                    out.append(w)
        return out^


def frame(mut s: Scene, q: Causal, at: Layout, title: String):
    at.times(s, title)
    for g in range(len(q.graphs)):
        var name = String("G", q.level[g])
        if g:
            name += String(" = U(G", q.level[g] - 1, ", ", q.graphs[q.parent[g]].label(q.root[g]).replace(" ", ""), ")")
        at.head(s, q, g, name, INK)


def nodes(mut s: Scene, q: Causal, at: Layout, walks: Walks):
    for g in range(len(q.graphs)):
        ref graph = q.graphs[g]
        for v in range(graph.size()):
            var on = walks.visited(q, g, v)
            var x = at.x(q, g, v)
            var y = at.y(q, g, v)
            var color = walks.colour[on[0]] if on else String(INK)
            s.circle(x, y, R, color, 2.6 if on else 1.2, "", not graph.alive[v])
            if len(on) > 1:
                s.circle(x, y, R - 3, walks.colour[on[1]], 2.0)
            s.label(x, y, graph.label(v).replace(" ", ""), R)


def key(mut s: Scene, walks: Walks, y: Float64, notes: List[String]) -> Float64:
    var x = 20.0
    for w in range(len(walks.events)):
        s.line(x, y, x + 28, y, walks.colour[w], 2.6)
        s.text(x + 36, y + 4, String("walk ", w + 1), 13, walks.colour[w], "start")
        x += 120
    for i in range(len(notes)):
        s.text(20, y + 26 + 20 * Float64(i), notes[i], 13, INK, "start")
    return y + 26 + 20 * Float64(len(notes))


def tail_of(q: Causal, i: Int) -> Int:
    """The graph the tail of event i is in."""
    return q.parent[q.events[i].graph] if q.events[i].jump else q.events[i].graph


# --------------------------------------------------------- the past cone


def cone(q: Causal, taken: List[Int], color: String, walk: Int, path: String) raises:
    """The causal graph, with the past cone of one walk: each event numbered by
    the first step that needs it."""
    var at = Layout(q, 100.0, 110.0)
    var s = Scene()
    frame(s, q, at, String("Past cone of walk ", walk, ": what had to happen before each step"))
    var first = q.past(taken)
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

    def join(mut s: Scene, a: Int, b: Int, dash: String) {imm x, imm y, imm first, imm color}:
        var dx = x[b] - x[a]
        var dy = y[b] - y[a]
        var f = HALF / max(abs(dx), abs(dy))
        var inside = first[a] > 0 and first[b] > 0
        s.edge(x[a] + dx * f, y[a] + dy * f, x[b] - dx * f, y[b] - dy * f, 0, color if inside else String(INK), 2.0 if inside else 0.7, 7.0, dash)

    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var tips = q.tips(i)
        for f in tips:
            join(s, f, i, "2 2" if len(tips) > 1 else ("7 4" if e.jump else ""))
        if e.walked >= 0 and not q.walked_is_implied(i, must):
            join(s, e.walked, i, "2 3")
    for i in range(len(q.events)):
        ref e = q.events[i]
        var names = q.names(i)
        var on = i in taken
        var tint = color if first[i] else String(INK)
        var from_ = names[0].replace(" ", "")
        var to = names[1].replace(" ", "")
        var l = x[i] - HALF
        var r = x[i] + HALF
        var t = y[i] - HALF
        var b = y[i] + HALF
        s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), tint, 3.2 if on else (1.6 if first[i] else 0.8), "7 4" if e.jump else "")
        var size = 10 if max(from_.byte_length(), to.byte_length()) < 8 else 8
        s.text(x[i], y[i] - 3, from_, size, tint)
        s.text(x[i], y[i] + 11, to, size, tint)
        if first[i]:
            s.text(l - 4, y[i] + 4, String(first[i]), 13, color, "end", True)
    var notes: List[String] = [
        "Coloured: in the past cone. Number: the first step of the walk that needs the event.",
        "Thick box: the walk crosses that edge. Thin coloured box: needed, but the walk never crosses it.",
        "Arrows are causes, and every one points down. Solid: the tip. Dashed: a jump. Dotted: the edge walked.",
        "A step back along an edge needs the edge and what it walks, not the step that first made it.",
    ]
    var y0 = at.bottom + 60
    for i in range(len(notes)):
        s.text(20, y0 + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(at.width, 860.0)), Int(y0 + 90))


# ------------------------------------------- the graphs, and with their events


def graphs(q: Causal, walks: Walks, boxes: Bool, path: String) raises:
    """The graphs of the two histories. With boxes, each edge is shown as its
    event too, and arrows go from each edge walked to the events that walk it."""
    var at = Layout(q, 100.0 if boxes else 70.0, 150.0 if boxes else 100.0)
    var s = Scene()
    frame(s, q, at, "Walks and events: the multiway causal graph" if boxes else "The two walks on their own graphs")
    var lab = Labeller()
    var x1 = List[Float64]()
    var y1 = List[Float64]()
    var x2 = List[Float64]()
    var y2 = List[Float64]()
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var g = tail_of(q, i)
        var ax = at.x(q, g, e.tail)
        var ay = at.y(q, g, e.tail)
        var bx = at.x(q, e.graph, e.head)
        var by = at.y(q, e.graph, e.head)
        # alone, arrows point at birth; with events, from cause to effect
        if not boxes and born_back(q.graphs[g].times[e.tail], q.graphs[e.graph].times[e.head]):
            swap(ax, bx)
            swap(ay, by)
        x1.append(ax)
        y1.append(ay)
        x2.append(bx)
        y2.append(by)
        lab.add(ax, ay, bx, by)

    var cx: List[Float64] = [0.0]
    var cy: List[Float64] = [0.0]
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var on = walks.takers(i)
        var color = walks.colour[on[0]] if on else String(INK)
        var width = 2.6 if on else 0.9
        var dash = String("7 4") if e.jump else String("")
        var k = i - 1
        var mx = (x1[k] + x2[k]) / 2
        var my = (y1[k] + y2[k]) / 2
        var half = 0.0
        if boxes:
            var names = q.names(i)
            var box = lab.boxed(
                s, k, names[0].replace(" ", ""), names[1].replace(" ", ""), R,
                color, color, width, 7.0, dash,
            )
            mx = box[0]
            my = box[1]
            half = box[2]
            if len(on) > 1:
                var l = mx - half + 3
                var r = mx + half - 3
                var t = my - 9
                var b = my + 9
                s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), walks.colour[on[1]], 1.6)
        else:
            s.edge(x1[k], y1[k], x2[k], y2[k], R, color, width, 8.0, dash)
            if len(on) > 1:
                s.edge(x1[k] + 6, y1[k], x2[k] + 6, y2[k], R, walks.colour[on[1]], 2.6, 8.0, dash)
        cx.append(mx)
        cy.append(my)
        walks.numbers(s, i, mx, my, half + (6.0 if not boxes else 0.0))
    if boxes:
        for i in range(1, len(q.events)):
            var w = q.events[i].walked
            if w < 0:
                continue
            var on = walks.takers(i)
            var dx = cx[i] - cx[w]
            var dy = cy[i] - cy[w]
            var f = HALF / max(abs(dx), abs(dy))
            s.edge(cx[w] + dx * f, cy[w] + dy * f, cx[i] - dx * f, cy[i] - dy * f, 0, walks.colour[on[0]] if on else String(INK), 1.6 if on else 0.7, 6.0, "2 3")
    nodes(s, q, at, walks)
    var notes: List[String]
    if boxes:
        notes = [
            "Circle: a node. Box: the event [x][y] that makes y. Solid: a step; dashed: a jump. Down is time.",
            "Dotted, box to box: the event walks that edge of the graph before. Dashed circle: a lasso of the graph before, so nothing grows below it.",
        ]
    else:
        notes = [
            "Each graph once, unfolded as the two walks need. Dashed: a jump. Arrows point at birth, so follow the step numbers.",
            "Dashed circle: a lasso of the graph before, so nothing grows below it.",
        ]
    var height = key(s, walks, at.bottom + 60, notes)
    save(s, path, Int(max(at.width, 860.0)), Int(height))


# ------------------------------------------------------------ causes alone


def causal(q: Causal, walks: Walks, path: String) raises:
    var at = Layout(q, 100.0, 110.0)
    var s = Scene()
    frame(s, q, at, "Causal graph of the two histories, and the events each walk takes")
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

    def join(mut s: Scene, a: Int, b: Int, color: String, width: Float64, dash: String) {imm x, imm y}:
        var dx = x[b] - x[a]
        var dy = y[b] - y[a]
        var f = HALF / max(abs(dx), abs(dy))
        s.edge(x[a] + dx * f, y[a] + dy * f, x[b] - dx * f, y[b] - dy * f, 0, color, width, 7.0, dash)

    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var tips = q.tips(i)
        for f in tips:
            # thick where a walk goes from this cause to this effect
            var color = String(INK)
            var width = 0.9
            for w in range(len(walks.events)):
                for k in range(1, len(walks.events[w])):
                    if walks.events[w][k - 1] == f and walks.events[w][k] == i:
                        color = walks.colour[w]
                        width = 2.6
            join(s, f, i, color, width, "2 2" if len(tips) > 1 else ("7 4" if e.jump else ""))
        if e.walked >= 0 and not q.walked_is_implied(i, must):
            join(s, e.walked, i, INK, 0.7, "2 3")
    for i in range(len(q.events)):
        ref e = q.events[i]
        var names = q.names(i)
        var on = walks.takers(i)
        var color = walks.colour[on[0]] if on else String(INK)
        var from_ = names[0].replace(" ", "")
        var to = names[1].replace(" ", "")
        for k in range(max(len(on), 1)):
            var h = HALF - 3 * Float64(k)
            var l = x[i] - h
            var r = x[i] + h
            var t = y[i] - h
            var b = y[i] + h
            s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), walks.colour[on[k]] if on else color, 2.4 if on else 1.2, "7 4" if e.jump else "")
        var size = 10 if max(from_.byte_length(), to.byte_length()) < 8 else 8
        s.text(x[i], y[i] - 3, from_, size, color)
        s.text(x[i], y[i] + 11, to, size, color)
        walks.numbers(s, i, x[i], y[i], HALF)
    var notes: List[String] = [
        "Box: the event [x][y]. A walk's events are coloured and numbered in the order it takes them.",
        "Solid: the walker had to be at x (finely dashed: one of these is enough). Dashed: a jump. Dotted: the edge walked.",
        "Thick colour: the walk goes from cause to effect. An arrow that another already implies is not drawn.",
    ]
    var height = key(s, walks, at.bottom + 60, notes)
    save(s, path, Int(max(at.width, 860.0)), Int(height))


def main() raises:
    var args = argv()
    var seeds: List[Int] = [1, 27]
    if len(args) > 2:
        seeds = [atol(args[1]), atol(args[2])]
    var q = Causal()
    var events = List[List[Int]]()
    for n in seeds:
        seed(n)
        var walk = walk_within(LEVELS)
        events.append(q.follow(walk))  # raises unless it is a walk of one history
        var names = List[String]()
        for word in walk:
            names.append(list_text(word).replace(" ", ""))
        print("seed", n, ":", " ".join(names))
    var colours: List[String] = [ORANGE, BLUE]
    for w in range(len(events)):
        var first = q.past(events[w])
        var may = q.past(events[w], False)
        var needed = 0
        var possible = 0
        var off = 0
        for i in range(len(first)):
            needed += Int(first[i] > 0)
            possible += Int(may[i] > 0)
            off += Int(first[i] > 0 and i not in events[w])
        print("walk", w + 1, ": past", needed, "events,", off, "off its path,", possible, "counting either-or")
        cone(q, events[w], colours[w], w + 1, String("figures/causal/pair-cone-", w + 1, ".svg"))
    var walks = Walks(events^)
    graphs(q, walks, False, "figures/causal/pair-graphs.svg")
    causal(q, walks, "figures/causal/pair-causal.svg")
    graphs(q, walks, True, "figures/causal/pair-multiway.svg")
