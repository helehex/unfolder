"""The union of walks that jump up, in time (docs/total-unfolding.md).

    mojo run -I mojo mojo/draw_total.mojo

Down is time, so every step goes one row down. An arrow points the way it was
born: the first entry that differs increases, so some point back up in time. Its
label is its signature, the change of each entry after the first.
"""

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN, PURPLE
from figures.render import save
from figures.total_layout import born_back, layout, span, span_order
from figures.labels import Labeller
from unfolding.total import Level, total_unfolding, birth_node, list_text, time


def signature(a: List[Int], b: List[Int]) raises -> String:
    """The change of each entry. A label that is one entry short repeats its last
    ([] repeats 0), so a jump reads 0...0+. Every change is 0, + or -, and
    nothing is 0 after the first that is not."""
    var out = String("")
    var moved = False
    for i in range(len(b)):
        var d = b[i] - (a[i] if i < len(a) else time(a))
        if d < -1 or d > 1 or (d == 0 and moved):
            raise Error("not a signature: " + list_text(a) + " to " + list_text(b))
        moved = moved or d != 0
        out += "0" if d == 0 else ("+" if d > 0 else "−")
    return out


struct Arrows(Movable):
    var lab: Labeller
    var text: List[String]
    var colour: List[String]

    def __init__(out self):
        self.lab = Labeller()
        self.text = List[String]()
        self.colour = List[String]()

    def add(
        mut self, a: List[Int], b: List[Int], xa: Float64, ya: Float64,
        xb: Float64, yb: Float64, colour: String,
    ) raises:
        """One step from a to b, drawn the way it was born."""
        var back = born_back(a, b)
        var text = signature(b, a) if back else signature(a, b)
        if back:
            self.lab.add(xb, yb, xa, ya)
        else:
            self.lab.add(xa, ya, xb, yb)
        self.text.append(text)
        self.colour.append(colour)


def figure(levels: List[Level], depth: Int, wide: Float64, path: String) raises:
    var tall = 76.0
    var top = 96.0
    var place = layout(levels, depth, 90.0, wide, 130.0)
    var y = List[List[Float64]]()
    var deepest = 0
    for k in range(depth):
        var ys = List[Float64]()
        for word in levels[k].words:
            deepest = max(deepest, time(word))
            ys.append(top + tall * Float64(time(word)))
        y.append(ys^)

    var s = Scene()
    var width = place.end - 40
    var foot = top + tall * Float64(deepest) + 36
    s.text(20, 24, "The total unfolding, its walks merged by label. Down is time.", 16, INK, "start", True)
    for t in range(deepest + 1):
        s.line(60, top + tall * Float64(t), width, top + tall * Float64(t), INK, 0.4, "1 5", 0.35)
        s.text(20, top + tall * Float64(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(depth):
        s.text(place.heads[k], 56, String("length ", k), 12)
        s.text(place.heads[k], 72, String(levels[k].size(), " node" if k == 0 else " nodes"), 10)

    var arrows = Arrows()
    for k in range(depth):
        for e in range(len(levels[k].from_) if k + 1 < depth else 0):
            var a = levels[k].from_[e]
            var b = levels[k].to[e]
            arrows.add(levels[k].words[a], levels[k + 1].words[b], place.x[k][a], y[k][a], place.x[k + 1][b], y[k + 1][b], BLUE)
        for e in range(len(levels[k].tail)):
            var a = levels[k].tail[e]
            var b = levels[k].head[e]
            arrows.add(levels[k].words[a], levels[k].words[b], place.x[k][a], y[k][a], place.x[k][b], y[k][b], INK)
    for e in range(len(arrows.text)):
        arrows.lab.draw(s, e, arrows.text[e], 5, arrows.colour[e], 0.8, 5.0, 9)
    for k in range(depth):
        for a in range(levels[k].size()):
            s.circle(place.x[k][a], y[k][a], 5, INK, 2.6 if k == 0 else 1.2)
            s.text(place.x[k][a] + 7, y[k][a] - 5, list_text(levels[k].words[a]), 8, INK, "start")

    s.line(20, foot, 52, foot, INK, 1.0)
    s.text(60, foot + 4, "a step along the graph", 12, INK, "start")
    s.line(20, foot + 20, 52, foot + 20, BLUE, 1.2)
    s.text(60, foot + 24, "a jump, in place of a repeat", 12, INK, "start")
    s.text(20, foot + 46, "Arrows point at birth: the first entry that differs increases.", 12, INK, "start")
    s.text(20, foot + 64, "Signature: the change of each entry. A missing entry repeats the last.", 12, INK, "start")
    save(s, path, Int(max(width + 30, 520.0)), Int(foot + 80))


def births(levels: List[Level], depth: Int, wide: Float64, tall: Float64, path: String) raises:
    """The merged total unfolding, each edge named by its birth node and coloured by that node's G_k."""
    # one colour for each G_k, as in draw_events.mojo
    var palette: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    var top = 100.0
    var place = layout(levels, depth, 90.0, wide, 150.0)
    var y = List[List[Float64]]()
    var deepest = 0
    for k in range(depth):
        var ys = List[Float64]()
        for word in levels[k].words:
            deepest = max(deepest, time(word))
            ys.append(top + tall * Float64(time(word)))
        y.append(ys^)

    var lab = Labeller()
    var names = List[String]()
    var colours = List[String]()
    var dashes = List[String]()

    def add(k: Int, a: Int, m: Int, b: Int, dash: String) raises {mut lab, mut names, mut colours, mut dashes, imm y, imm place, imm levels, imm palette}:
        ref u = levels[k].words[a]
        ref v = levels[m].words[b]
        var parent = birth_node(u, v)
        if born_back(u, v):
            lab.add(place.x[m][b], y[m][b], place.x[k][a], y[k][a])
        else:
            lab.add(place.x[k][a], y[k][a], place.x[m][b], y[m][b])
        names.append(list_text(parent).replace(" ", ""))
        colours.append(palette[len(parent)])
        dashes.append(dash)

    for k in range(depth):
        for e in range(len(levels[k].from_) if k + 1 < depth else 0):
            add(k, levels[k].from_[e], k + 1, levels[k].to[e], "7 4")
        for e in range(len(levels[k].tail)):
            add(k, levels[k].tail[e], k, levels[k].head[e], "")

    var s = Scene()
    var width = place.end - 40
    var foot = top + tall * Float64(deepest) + 50
    s.text(20, 28, String("The total unfolding to G", depth, ", merged by label. Each edge carries its birth node."), 17, INK, "start", True)
    for t in range(deepest + 1):
        s.line(60, top + tall * Float64(t), width, top + tall * Float64(t), INK, 0.4, "1 5", 0.35)
        s.text(20, top + tall * Float64(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(depth):
        s.text(place.heads[k], 62, String("G", k + 1), 15, palette[k], "middle", True)
    for e in range(len(names)):
        lab.draw(s, e, names[e], 5, colours[e], 0.9, 5.0, 8, dashes[e])
    for k in range(depth):
        for a in range(levels[k].size()):
            var name = list_text(levels[k].words[a])
            s.circle(place.x[k][a], y[k][a], 5, palette[k], 2.0)
            s.text(place.x[k][a] + 7, y[k][a] - 5, name.replace(" ", ""), 8, INK, "start")

    var notes: List[String] = [
        "Edge label: its birth node, the longest prefix its two ends share. Colour: the G_k the birth node is in.",
        "Node rings have the colour of their own G_k.",
        "Solid: a step along a graph. Dashed: a jump, born of the node it leaves. Down is time.",
        "Arrows point at birth: the first entry that differs increases.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width + 30, 760.0)), Int(foot + 90))


def columns(levels: List[Level], depth: Int, path: String) raises:
    """The merged total unfolding to G_depth with no node or edge named, for
    sizes where names would not be read. A node is at (the node of the level
    before that its label extends, its time): the first names its column, and the
    jump from there lands on the column's first node, so no jump is drawn. Each
    group of columns is ordered for short arrows."""
    var palette: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    var wide = 38.0
    var tall = 88.0
    var top = 108.0
    var y = List[List[Float64]]()
    var x = List[List[Float64]]()
    var heads = List[Float64]()  # of each column, in drawing order
    var names = List[String]()
    var middle = List[Float64]()
    var at = 70.0
    var deepest = 0
    for k in range(depth):
        ref level = levels[k]
        var above = 1 if k == 0 else levels[k - 1].size()
        var column = List[Int]()  # of each node: a node of the level before
        for w in level.words:
            var prefix = w.copy()
            if k:
                _ = prefix.pop()
            column.append(levels[k - 1].find(prefix) if k else 0)
        var weight = List[List[Int]]()
        for _ in range(above):
            weight.append(List[Int](length=above, fill=0))
        for e in range(len(level.tail)):
            var a = column[level.tail[e]]
            var b = column[level.head[e]]
            weight[a][b] += 1
            weight[b][a] += 1
        var order = span_order(weight)
        var colex = List[Int]()
        for i in range(above):
            colex.append(i)
        print("G" + String(k + 1), ": span", span(colex, weight), "in colex order,", span(order, weight), "reordered")
        var place = List[Float64](length=above, fill=0.0)
        for i in range(above):
            place[order[i]] = at + wide * Float64(i)
            heads.append(place[order[i]])
            names.append(list_text(levels[k - 1].words[order[i]]).replace(" ", "") if k else String(""))
        var xs = List[Float64]()
        var ys = List[Float64]()
        for a in range(level.size()):
            deepest = max(deepest, time(level.words[a]))
            xs.append(place[column[a]])
            ys.append(top + tall * Float64(time(level.words[a])))
        x.append(xs^)
        y.append(ys^)
        middle.append(at + wide * Float64(above - 1) / 2)
        at += wide * Float64(above - 1) + 70

    var s = Scene()
    var width = at - 40
    var foot = top + tall * Float64(deepest) + 44
    s.text(20, 28, String("The total unfolding to G", depth, ", merged by label. Down is time."), 18, INK, "start", True)
    for t in range(deepest + 1):
        s.line(52, top + tall * Float64(t), width, top + tall * Float64(t), INK, 0.4, "1 5", 0.3)
        s.text(16, top + tall * Float64(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(depth):
        s.text(middle[k], 56, String("G", k + 1), 15, palette[k], "middle", True)
    for i in range(len(heads)):
        # in two rows, so that neighbouring names do not run together
        s.text(heads[i], 74 + 12 * Float64(i % 2), names[i], 8, INK, "middle")
    for k in range(depth):
        ref level = levels[k]
        for e in range(len(level.tail)):
            var a = level.tail[e]
            var b = level.head[e]
            var born = birth_node(level.words[a], level.words[b])
            if born_back(level.words[a], level.words[b]):
                a, b = b, a
            # long arrows cross many columns: fainter, so the near ones can be followed
            var far = abs(x[k][b] - x[k][a]) > 3.5 * wide
            s.edge(x[k][a], y[k][a], x[k][b], y[k][b], 3, palette[len(born)], 0.7 if far else 1.0, 5.0, opacity=0.4 if far else 1.0)
    for k in range(depth):
        for a in range(levels[k].size()):
            s.circle(x[k][a], y[k][a], 3, palette[k], 1.3)
    var notes: List[String] = [
        "A node's label is its column's name followed by its time. Arrows point at birth; no names on nodes or arrows.",
        "The jump from a node is not drawn: it lands on the top node of the column with that node's name.",
        "Arrow colour: the G_k of its birth node. Columns are ordered for short arrows, not in colex order; the longest arrows are faint.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width + 30, 760.0)), Int(foot + 60))


def main() raises:
    var levels = total_unfolding(5)
    var sizes: List[Int] = [1, 2, 7, 39, 386]
    for k in range(5):
        print("length", k, ":", levels[k].size(), "nodes,", len(levels[k].tail), "arrows")
        if levels[k].size() != sizes[k]:
            raise Error("sizes changed")
    figure(levels, 3, 120, "figures/total/length-2.svg")
    figure(levels, 4, 96, "figures/total/length-3.svg")
    births(levels, 4, 110, 100, "build/figures/total/births-g4.svg")
    births(levels, 5, 110, 140, "build/figures/total/births-g5.svg")
    columns(levels, 5, "build/figures/total/total-g5.svg")
