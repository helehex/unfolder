"""The union of walks that jump up, in time (docs/total-unfolding.md).

    mojo run -I mojo mojo/draw_total.mojo

Down is time, so every step goes one row down. An arrow points the way it was
born: the first entry that differs increases, so some point back up in time. Its
label is its signature, the change of each entry after the first.
"""

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN, PURPLE, RED, TEAL, PINK, GOLD, BROWN
from figures.render import save
from figures.total_layout import born_back, layout
from figures.labels import Labeller
from unfolding.total import Level, total_unfolding, list_text, time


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


def birth(a: List[Int], b: List[Int]) -> List[Int]:
    """The birth node of an edge or jump from a to b: the longest prefix the two
    labels share, the node whose stay made the edge. For a jump it is the node left."""
    var out = List[Int]()
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            break
        out.append(a[i])
    return out^


def births(levels: List[Level], depth: Int, wide: Float64, tall: Float64, path: String) raises:
    """The merged total unfolding, each edge named and coloured by its birth node."""
    var palette: List[String] = [
        BLUE, ORANGE, GREEN, PURPLE, RED, TEAL, PINK, GOLD, BROWN
    ]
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

    # birth nodes take colours in turn, shortest label first
    var colour = Dict[String, String]()
    for k in range(depth - 1):
        for word in levels[k].words:
            colour[list_text(word)] = palette[len(colour) % len(palette)]

    var lab = Labeller()
    var names = List[String]()
    var colours = List[String]()
    var dashes = List[String]()

    def add(k: Int, a: Int, m: Int, b: Int, dash: String) raises {mut lab, mut names, mut colours, mut dashes, imm y, imm place, imm levels, imm colour}:
        ref u = levels[k].words[a]
        ref v = levels[m].words[b]
        var parent = list_text(birth(u, v))
        if born_back(u, v):
            lab.add(place.x[m][b], y[m][b], place.x[k][a], y[k][a])
        else:
            lab.add(place.x[k][a], y[k][a], place.x[m][b], y[m][b])
        names.append(parent.replace(" ", ""))
        colours.append(colour[parent])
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
        s.text(place.heads[k], 62, String("G", k + 1), 15, INK, "middle", True)
    for e in range(len(names)):
        lab.draw(s, e, names[e], 5, colours[e], 0.9, 5.0, 8, dashes[e])
    for k in range(depth):
        for a in range(levels[k].size()):
            var name = list_text(levels[k].words[a])
            var parent = k + 1 < depth
            s.circle(place.x[k][a], y[k][a], 5, colour[name] if parent else INK, 3.0 if parent else 1.2)
            s.text(place.x[k][a] + 7, y[k][a] - 5, name.replace(" ", ""), 8, INK, "start")

    var notes: List[String] = [
        "Edge label and colour: the birth node, the longest prefix its two ends share. That node's ring has the same colour.",
        "Solid: a step along a graph. Dashed: a jump, born of the node it leaves. Down is time.",
        "Arrows point at birth: the first entry that differs increases. Colours repeat, so read the label.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width + 30, 760.0)), Int(foot + 70))


def back_in_time(path: String) raises:
    """One walk whose last step goes back in time (`walk_steps_back` in
    lean/Unfolding/Total.lean)."""
    var words: List[List[Int]] = [
        List[Int](), [1], [1, 2], [1, 2, 3], [2, 3, 4], [1, 2, 5], [1, 3, 4]
    ]
    var ticks: List[Int] = [0, 1, 2, 3, 4, 5, 4]
    var across: List[Int] = [0, 1, 2, 3, 4, 5, 6]

    var s = Scene()
    s.text(20, 24, "One walk. Down is the label's time.", 16, INK, "start", True)
    for t in range(6):
        var y = 70.0 + 56.0 * Float64(t)
        s.line(60, y, 560, y, INK, 0.4, "1 5", 0.35)
        s.text(20, y + 4, String("t = ", t), 11, INK, "start")
    var x = List[Float64]()
    var y = List[Float64]()
    for i in range(len(words)):
        x.append(90.0 + 70.0 * Float64(across[i]))
        y.append(70.0 + 56.0 * Float64(ticks[i]))
    for i in range(len(words) - 1):
        var back = born_back(words[i], words[i + 1])
        var a = i + 1 if back else i
        var b = i if back else i + 1
        s.edge(x[a], y[a], x[b], y[b], 5, BLUE if i < 3 else INK, 1.3, 8.0)
    for i in range(len(words)):
        s.circle(x[i], y[i], 5, INK, 1.2)
        s.text(x[i] + 8, y[i] + (16.0 if ticks[i] == 5 else -6.0), list_text(words[i]), 11, INK, "start")
    s.line(20, 390, 52, 390, BLUE, 1.3)
    s.text(60, 394, "a jump", 12, INK, "start")
    s.line(150, 390, 182, 390, INK, 1.3)
    s.text(190, 394, "a step along the graph G4", 12, INK, "start")
    s.text(20, 416, "Arrows point at birth. The walk starts at [], runs left to right, and ends at time 4.", 12, INK, "start")
    save(s, path, 580, 430)


def main() raises:
    var levels = total_unfolding(5)
    var sizes: List[Int] = [1, 2, 7, 39, 386]
    for k in range(5):
        print("length", k, ":", levels[k].size(), "nodes,", len(levels[k].tail), "arrows")
        if levels[k].size() != sizes[k]:
            raise Error("sizes changed")
    figure(levels, 3, 120, "figures/total/length-2.svg")
    figure(levels, 4, 96, "figures/total/length-3.svg")
    back_in_time("figures/total/walk-back.svg")
    births(levels, 4, 110, 100, "figures/total/births-g4.svg")
    births(levels, 5, 110, 140, "figures/total/births-g5.svg")
