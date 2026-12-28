"""The nodes of G1 to Gn and the edges of G2 to G(n+1), over every history, each
edge under what its step crossed: an edge of the graph before, or for a stay a
node. So the edges with one birth node form the trees under that node.

It is drawn twice: unmerged, and with nodes and edges of one label merged.

    mojo run -I mojo mojo/draw_tree.mojo [n, default 3]
"""

from std.math import sqrt
from std.sys import argv

from figures.render import save
from figures.scene import Scene, INK, BLUE, GREEN, ORANGE, PURPLE
from unfolding.causal import Causal

comptime SLOT = 54.0
comptime TICK = 100.0
comptime HALF = 22.0
comptime R = 18.0
comptime TOP = 90.0


struct Item(Copyable, Movable):
    """A circle (a node) or a box (an edge or jump) of the figure."""

    var event: Int
    """The event of a box, or -1 for a node."""
    var graph: Int
    var node: Int
    var time: Int
    var dead: Bool
    """A lasso, in every history that the circle stands for."""
    var children: List[Int]
    """Laid out under this item: the edges that crossed it, the node it makes
    and, from a node, the jumps."""
    var x: Float64

    def __init__(out self, event: Int, graph: Int, node: Int, time: Int):
        self.event = event
        self.graph = graph
        self.node = node
        self.time = time
        self.dead = True
        self.children = List[Int]()
        self.x = 0.0


struct Figure(Movable):
    var items: List[Item]
    var index: Dict[String, Int]
    var birth: List[Int]
    """Arrows from what a step crossed to the box of the edge it made, as pairs."""
    var ends: List[Int]
    """Arrows from a node to a box, or from a box to a node, as pairs."""
    var seen: Dict[String, Bool]
    var merged: Bool

    def __init__(out self, merged: Bool):
        self.items = List[Item]()
        self.index = Dict[String, Int]()
        self.birth = List[Int]()
        self.ends = List[Int]()
        self.seen = Dict[String, Bool]()
        self.merged = merged

    def node(mut self, q: Causal, g: Int, v: Int) raises -> Int:
        var key = q.graphs[g].label(v) if self.merged else String("n ", g, " ", v)
        if key not in self.index:
            self.index[key] = len(self.items)
            self.items.append(Item(-1, g, v, q.graphs[g].time(v)))
        var at = self.index[key]
        self.items[at].dead = self.items[at].dead and not q.graphs[g].alive[v]
        return at

    def box(mut self, q: Causal, i: Int) raises -> Int:
        ref e = q.events[i]
        var names = q.names(i)
        var key = names[0] + names[1] if self.merged else String("e ", i)
        if key not in self.index:
            self.index[key] = len(self.items)
            self.items.append(Item(i, e.graph, e.head, q.graphs[e.graph].time(e.head)))
        return self.index[key]

    def link(mut self, a: Int, b: Int, birth: Bool, child: Bool) raises:
        """An arrow from a to b, once; b is laid out under a if `child`."""
        var key = String(a, " ", b, " ", birth)
        if key in self.seen:
            return
        self.seen[key] = True
        if birth:
            self.birth.append(a)
            self.birth.append(b)
        else:
            self.ends.append(a)
            self.ends.append(b)
        if child:
            var under = String("under ", b)
            if under not in self.seen:
                self.seen[under] = True
                self.items[a].children.append(b)

    def build(mut self, q: Causal, levels: Int) raises:
        _ = self.node(q, 0, 0)
        for i in range(1, len(q.events)):
            ref e = q.events[i]
            var shown = e.level <= levels  # whether the nodes of its graph are drawn
            if e.jump:
                if shown:
                    var box = self.box(q, i)
                    self.link(self.node(q, q.parent[e.graph], e.tail), box, False, True)
                    self.link(box, self.node(q, e.graph, e.head), False, True)
                continue
            var box = self.box(q, i)
            var crossed: Int
            if e.walked >= 0:
                crossed = self.box(q, e.walked)
            else:
                var below = q.parent[e.graph]
                crossed = self.node(q, below, q.graphs[e.graph].column[e.tail])
            self.link(crossed, box, True, True)
            if shown:
                self.link(self.node(q, e.graph, e.tail), box, False, False)
                self.link(box, self.node(q, e.graph, e.head), False, True)

    def place(mut self, i: Int, mut slot: Int):
        """A column for each leaf, a parent in the middle of its children."""
        var children = self.items[i].children.copy()
        if len(children) == 0:
            self.items[i].x = 90.0 + SLOT * Float64(slot)
            slot += 1
            return
        for c in children:
            self.place(c, slot)
        self.items[i].x = (self.items[children[0]].x + self.items[children[len(children) - 1]].x) / 2

    def y(self, i: Int) -> Float64:
        """A node at its time, a box halfway between the times of its ends."""
        var half = 0.5 if self.items[i].event >= 0 else 0.0
        return TOP + TICK * (Float64(self.items[i].time) - half)


def colour(level: Int) -> String:
    var all: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    return all[(level - 1) % len(all)]


def arrow(mut s: Scene, f: Figure, a: Int, b: Int, color: String, width: Float64, dash: String):
    var dx = f.items[b].x - f.items[a].x
    var dy = f.y(b) - f.y(a)
    var length = sqrt(dx * dx + dy * dy)
    var far = max(abs(dx), abs(dy))
    var from_ = HALF / far if f.items[a].event >= 0 else R / length
    var to = HALF / far if f.items[b].event >= 0 else R / length
    s.edge(f.items[a].x + dx * from_, f.y(a) + dy * from_, f.items[b].x - dx * to, f.y(b) - dy * to, 0, color, width, 6.0, dash)


def draw(q: Causal, levels: Int, merged: Bool, path: String) raises:
    var f = Figure(merged)
    f.build(q, levels)
    var slot = 0
    f.place(0, slot)
    var last = 0
    var boxes = 0
    for item in f.items:
        last = max(last, item.time)
        boxes += Int(item.event >= 0)

    var s = Scene()
    var width = 90.0 + SLOT * Float64(slot) + 20
    var title = String("Nodes to G", levels, " and edges to G", levels + 1, ", every history")
    if merged:
        title += ", merged by label"
    s.text(20, 28, title, 17, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + TICK * Float64(t)
        s.line(60, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("t = ", t), 12, INK, "start")
    for k in range(len(f.ends) // 2):
        var a = f.ends[2 * k]
        var b = f.ends[2 * k + 1]
        var event = f.items[b].event if f.items[b].event >= 0 else f.items[a].event
        arrow(s, f, a, b, INK, 0.8, "7 4" if q.events[event].jump else "")
    for k in range(len(f.birth) // 2):
        var b = f.birth[2 * k + 1]
        arrow(s, f, f.birth[2 * k], b, colour(q.events[f.items[b].event].level), 1.3, "")
    for i in range(len(f.items)):
        ref item = f.items[i]
        var x = item.x
        var y = f.y(i)
        var color = colour(q.level[item.graph])
        ref g = q.graphs[item.graph]
        if item.event < 0:
            s.circle(x, y, R, color, 2.0, "", item.dead)
            s.label(x, y, g.label(item.node).replace(" ", ""), R)
            continue
        ref e = q.events[item.event]
        var names = q.names(item.event)
        var l = x - HALF
        var r = x + HALF
        var t = y - HALF
        var b = y + HALF
        s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), color, 1.5, "7 4" if e.jump else "")
        s.text(x, y - 3, names[0].replace(" ", ""), 8, color)
        s.text(x, y + 11, names[1].replace(" ", ""), 8, color)
        if e.level > 2 and not merged:
            var root = g_root(q, e.graph)
            s.text(x, b + 11, "root " + root, 7, INK)

    var foot = TOP + TICK * Float64(last) + 50
    var x = 20.0
    for k in range(1, levels + 2):
        s.line(x, foot, x + 28, foot, colour(k), 2.4)
        s.text(x + 36, foot + 4, String("G", k), 13, colour(k), "start")
        x += 90
    var notes: List[String] = [
        "Circle: a node (dashed: a lasso). Box: an edge [x][y] of one graph (under it, its root), halfway between the times of x and y.",
        "Colour arrow: from what a step crossed (an edge, or for a stay a node) to the edge it made. It is the edge's parent.",
        "Grey arrows: from x to the box to y, the two ends of an edge or a jump (dashed). Down is time. Jumps into the last graph are left out.",
        "The same labels twice are two different nodes or edges, of different histories.",
    ]
    if merged:
        notes[0] = "Circle: a node label (dashed: a lasso in every history). Box: an edge label [x][y], halfway between the times of x and y."
        notes[3] = "Each arrow is real in some history. Shapes side by side need not exist in the same one."
    for i in range(len(notes)):
        s.text(20, foot + 26 + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width, 900.0)), Int(foot + 106))
    print(path, ":", len(f.items) - boxes, "nodes,", boxes, "boxes,", len(f.birth) // 2, "parent arrows")


def g_root(q: Causal, g: Int) -> String:
    return q.graphs[q.parent[g]].label(q.root[g]).replace(" ", "")


def main() raises:
    var args = argv()
    var levels = atol(args[1]) if len(args) > 1 else 3
    var q = Causal()
    q.every(levels + 1)
    draw(q, levels, False, "figures/causal/birth-tree.svg")
    draw(q, levels, True, "figures/causal/birth-tree-merged.svg")
