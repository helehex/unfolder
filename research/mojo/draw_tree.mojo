"""The trees of edges with the given birth nodes, over every history to G4.
An edge's parent is the edge of the graph before that it walks, so the top is
an edge made by staying on the birth node. A birth node stayed on in several
graphs has a tree for each.

It is drawn twice: as it is, and with edges of one label merged, which keeps
each edge's parent (its label gives it) and loses which edges share a history.

    mojo run -I mojo mojo/draw_tree.mojo [birth nodes, such as "[]" "[1]" "[2]"]
"""

from std.sys import argv

from figures.render import save
from figures.scene import Scene, INK, BLUE, GREEN, ORANGE
from unfolding.causal import Causal

comptime LEVELS = 4
comptime SLOT = 54.0
comptime TICK = 96.0
comptime HALF = 22.0
comptime TOP = 110.0


def place(q: Causal, children: List[List[Int]], i: Int, mut x: List[Float64], mut slot: Int):
    """A column for each leaf, a parent in the middle of its children."""
    if len(children[i]) == 0:
        x[i] = 90.0 + SLOT * Float64(slot)
        slot += 1
        return
    for c in children[i]:
        place(q, children, c, x, slot)
    x[i] = (x[children[i][0]] + x[children[i][len(children[i]) - 1]]) / 2


def figure(q: Causal, births: List[String], merged: Bool, path: String) raises:
    var members = List[Int]()
    var children = List[List[Int]](length=len(q.events), fill=List[Int]())
    var x = List[Float64](length=len(q.events), fill=0.0)
    var y = List[Float64](length=len(q.events), fill=0.0)
    var slot = 0
    var middles = List[Float64]()  # of the trees of each birth node
    for birth in births:
        var tops = List[Int]()
        var shown = Dict[String, Int]()  # merged: the event drawn for each label
        var rep = List[Int](length=len(q.events), fill=-1)
        var had = len(members)
        for i in range(1, len(q.events)):
            if q.events[i].jump:
                continue
            ref top = q.events[q.birth(i)]
            var vertex = q.graphs[top.graph].column[top.tail]
            if q.graphs[q.parent[top.graph]].label(vertex).replace(" ", "") != birth:
                continue
            rep[i] = i
            if merged:
                var pair = q.names(i)
                var key = pair[0] + pair[1]
                if key in shown:
                    rep[i] = shown[key]
                    continue
                shown[key] = i
            members.append(i)
            if q.events[i].walked < 0:
                tops.append(i)
            else:
                children[rep[q.events[i].walked]].append(i)
        if len(members) == had:
            raise Error("no edge of a graph to G4 has birth node " + birth)
        var first = slot
        for t in tops:
            place(q, children, t, x, slot)
        middles.append(90.0 + SLOT * Float64(first + slot - 1) / 2)
        print("birth", birth, ":", len(members) - had, "edges in", len(tops), "trees", "(merged)" if merged else "")
        slot += 1  # a gap before the next birth node
    slot -= 1
    var last = 0
    for i in members:
        ref e = q.events[i]
        var time = q.graphs[e.graph].time(e.head)
        last = max(last, time)
        y[i] = TOP + TICK * Float64(time)

    var s = Scene()
    var width = 90.0 + SLOT * Float64(slot) + 20
    var title = String("Trees of edges by birth node, every history to G4")
    if merged:
        title += ", merged by label"
    s.text(20, 28, title, 17, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + TICK * Float64(t)
        s.line(60, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("t = ", t), 12, INK, "start")
    for b in range(len(births)):
        s.text(middles[b], TOP + TICK - 20, "birth node " + births[b], 15, INK, "middle", True)
    var colours: List[String] = [INK, BLUE, GREEN, ORANGE]
    for i in members:
        for c in children[i]:
            var dx = x[c] - x[i]
            var dy = y[c] - y[i]
            var f = HALF / max(abs(dx), abs(dy))
            s.edge(x[i] + dx * f, y[i] + dy * f, x[c] - dx * f, y[c] - dy * f, 0, colours[q.events[c].level - 1], 1.1, 6.0)
    for i in members:
        ref e = q.events[i]
        var color = colours[e.level - 1]
        var names = q.names(i)
        var l = x[i] - HALF
        var r = x[i] + HALF
        var t = y[i] - HALF
        var b = y[i] + HALF
        s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), color, 1.5)
        s.text(x[i], y[i] - 3, names[0].replace(" ", ""), 8, color)
        s.text(x[i], y[i] + 11, names[1].replace(" ", ""), 8, color)
        # which history: the root its graph was unfolded about
        if e.level > 2 and not merged:
            var root = q.graphs[q.parent[e.graph]].label(q.root[e.graph]).replace(" ", "")
            s.text(x[i], b + 11, "root " + root, 7, INK)
    var foot = TOP + TICK * Float64(last) + 60
    var x0 = 20.0
    for k in range(2, LEVELS + 1):
        s.line(x0, foot, x0 + 28, foot, colours[k - 1], 2.4)
        s.text(x0 + 36, foot + 4, String("G", k), 13, colours[k - 1], "start")
        x0 += 90
    var notes: List[String] = [
        "Box: an edge [x][y] of one graph, earlier end on top. Under it, the root its graph was unfolded about.",
        "Arrow: from an edge to each edge of the next graph that walks it. Down is time.",
        "The same labels in two boxes are edges of different histories.",
    ]
    if merged:
        notes = [
            "Box: a label [x][y], once. Arrow: from an edge to the edges that walk it. Down is time.",
            "Each arrow is real in some history. Boxes side by side need not exist in the same one.",
        ]
    for i in range(len(notes)):
        s.text(20, foot + 26 + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width, 760.0)), Int(foot + 86))


def main() raises:
    var args = argv()
    var births = List[String]()
    for i in range(1, len(args)):
        births.append(String(args[i]))
    if len(births) == 0:
        births = ["[]", "[1]", "[2]"]
    var q = Causal()
    q.every(LEVELS)
    figure(q, births, False, "figures/causal/birth-tree.svg")
    figure(q, births, True, "figures/causal/birth-tree-merged.svg")
