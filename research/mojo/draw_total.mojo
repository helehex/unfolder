"""The union of walks that jump up, in time (docs/total-unfolding.md).

    mojo run -I mojo mojo/draw_total.mojo

Down is time, so every step goes one row down. An arrow points the way it was
born: the first entry that differs increases, so some point back up in time. Its
label is its signature, the change of each entry after the first.
"""

from figures.scene import Scene, INK, BLUE
from figures.render import save
from figures.labels import Labeller
from unfolding.total import Level, total_unfolding, list_text, time


def born_back(a: List[Int], b: List[Int]) -> Bool:
    """The first entry that differs goes down from a to b."""
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            return b[i] < a[i]
    return False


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
    var x = List[List[Float64]]()
    var y = List[List[Float64]]()
    var order = List[List[Int]]()  # place in reading order: time, then column
    var heads = List[Float64]()  # the middle of each level
    var left = 90.0
    var deepest = 0
    for k in range(depth):
        ref level = levels[k]
        var col = List[Int]()
        var columns = 1
        for w in level.words:
            if k == 0:
                col.append(0)
                continue
            var prefix = w.copy()
            _ = prefix.pop()
            col.append(order[k - 1][levels[k - 1].find(prefix)])
            columns = levels[k - 1].size()
        var rank = List[Int]()
        var xs = List[Float64]()
        var ys = List[Float64]()
        for a in range(level.size()):
            var t = time(level.words[a])
            deepest = max(deepest, t)
            var before = 0
            for b in range(level.size()):
                var s = time(level.words[b])
                if s < t or (s == t and col[b] < col[a]):
                    before += 1
            rank.append(before)
            xs.append(left + wide * Float64(col[a]))
            ys.append(top + tall * Float64(t))
        order.append(rank^)
        x.append(xs^)
        y.append(ys^)
        heads.append(left + wide * Float64(columns - 1) / 2)
        left += wide * Float64(columns - 1) + 130

    var s = Scene()
    var width = left - 40
    var foot = top + tall * Float64(deepest) + 36
    s.text(20, 24, "The total unfolding, its walks merged by label. Down is time.", 16, INK, "start", True)
    for t in range(deepest + 1):
        s.line(60, top + tall * Float64(t), width, top + tall * Float64(t), INK, 0.4, "1 5", 0.35)
        s.text(20, top + tall * Float64(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(depth):
        s.text(heads[k], 56, String("length ", k), 12)
        s.text(heads[k], 72, String(levels[k].size(), " node" if k == 0 else " nodes"), 10)

    var arrows = Arrows()
    for k in range(depth):
        for e in range(len(levels[k].from_) if k + 1 < depth else 0):
            var a = levels[k].from_[e]
            var b = levels[k].to[e]
            arrows.add(levels[k].words[a], levels[k + 1].words[b], x[k][a], y[k][a], x[k + 1][b], y[k + 1][b], BLUE)
        for e in range(len(levels[k].tail)):
            var a = levels[k].tail[e]
            var b = levels[k].head[e]
            arrows.add(levels[k].words[a], levels[k].words[b], x[k][a], y[k][a], x[k][b], y[k][b], INK)
    for e in range(len(arrows.text)):
        arrows.lab.draw(s, e, arrows.text[e], 5, arrows.colour[e], 0.8, 5.0, 9)
    for k in range(depth):
        for a in range(levels[k].size()):
            s.circle(x[k][a], y[k][a], 5, INK, 2.6 if k == 0 else 1.2)
            s.text(x[k][a] + 7, y[k][a] - 5, list_text(levels[k].words[a]), 8, INK, "start")

    s.line(20, foot, 52, foot, INK, 1.0)
    s.text(60, foot + 4, "a step along the graph", 12, INK, "start")
    s.line(20, foot + 20, 52, foot + 20, BLUE, 1.2)
    s.text(60, foot + 24, "a jump, in place of a repeat", 12, INK, "start")
    s.text(20, foot + 46, "Arrows point at birth: the first entry that differs increases.", 12, INK, "start")
    s.text(20, foot + 64, "Signature: the change of each entry. A missing entry repeats the last.", 12, INK, "start")
    save(s, path, Int(max(width + 30, 520.0)), Int(foot + 80))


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
    var levels = total_unfolding(4)
    var sizes: List[Int] = [1, 2, 7, 39]
    for k in range(4):
        print("length", k, ":", levels[k].size(), "nodes,", len(levels[k].tail), "arrows")
        if levels[k].size() != sizes[k]:
            raise Error("sizes changed")
    figure(levels, 3, 120, "figures/total/length-2.svg")
    figure(levels, 4, 96, "figures/total/length-3.svg")
    back_in_time("figures/total/walk-back.svg")
