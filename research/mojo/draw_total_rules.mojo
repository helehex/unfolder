"""The total unfolding of six rules, side by side (docs/total-unfolding-rules.md).

    mojo run -I mojo -I experiments mojo/draw_total_rules.mojo

Down is time, the same in every panel. A node's column is the node of the
previous level that it is named after, so a jump goes straight down.
"""

from figures.scene import Scene, INK, BLUE
from figures.render import save
from figures.levels import Level, time
from total_rules import total, total_no_stay, KEPT, VERTEX, LOOPS, EDGE, ARC

comptime WIDE = 34.0
comptime TALL = 40.0
comptime TOP = 70.0
comptime R = 4.0


def born_back(a: List[Int], b: List[Int]) -> Bool:
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            return b[i] < a[i]
    return False


def panel(mut s: Scene, levels: List[Level], first: Int, left: Float64, title: String) raises -> Float64:
    """Levels `first` .. 2 from x = left. Returns the right-hand edge."""
    var x = List[List[Float64]]()
    var y = List[List[Float64]]()
    var at = left
    var order = List[List[Int]]()  # reading order: time, then column
    for k in range(len(levels)):
        ref level = levels[k]
        var col = List[Int]()
        var columns = 1
        for w in level.words:
            if k <= first:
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
            var before = 0
            for b in range(level.size()):
                var u = time(level.words[b])
                if u < t or (u == t and col[b] < col[a]):
                    before += 1
            rank.append(before)
            xs.append(at + WIDE * Float64(col[a]))
            ys.append(TOP + TALL * Float64(t))
        order.append(rank^)
        x.append(xs^)
        y.append(ys^)
        if level.size():
            at += WIDE * Float64(columns - 1) + WIDE

    var right = at - WIDE
    for k in range(len(levels)):
        for e in range(len(levels[k].from_) if k + 1 < len(levels) else 0):
            var a = levels[k].from_[e]
            var b = levels[k].to[e]
            s.edge(x[k][a], y[k][a], x[k + 1][b], y[k + 1][b], R, BLUE, 1.3, 6.0)
        for e in range(len(levels[k].tail)):
            var a = levels[k].tail[e]
            var b = levels[k].head[e]
            if born_back(levels[k].words[a], levels[k].words[b]):
                a, b = b, a
            s.edge(x[k][a], y[k][a], x[k][b], y[k][b], R, INK, 1.0, 6.0)
    for k in range(len(levels)):
        for a in range(levels[k].size()):
            s.circle(x[k][a], y[k][a], R, INK, 2.6 if k == first and time(levels[k].words[a]) == first else 1.2)
    s.text((left + right) / 2, 44, title, 12)
    return right


def main() raises:
    var s = Scene()
    var panels: List[List[Level]] = [
        total(KEPT, 2), total(VERTEX, 2), total_no_stay(2),
        total(LOOPS, 2), total(EDGE, 2), total(ARC, 2),
    ]
    var titles: List[String] = [
        "arrows kept", "current rule", "no stays", "loops closed", "no edge twice", "no arrow twice",
    ]
    var deepest = 0
    for p in panels:
        for level in p:
            for w in level.words:
                deepest = max(deepest, time(w))
    var left = 72.0
    for i in range(len(panels)):
        var right = panel(s, panels[i], 1 if i == 2 else 0, left, titles[i])
        left = right + 74
    var width = left - 40
    for t in range(deepest + 1):
        var h = TOP + TALL * Float64(t)
        s.line(44, h, width, h, INK, 0.4, "1 5", 0.35)
        s.text(14, h + 4, String("t = ", t), 10, INK, "start")
    var foot = TOP + TALL * Float64(deepest) + 34
    s.text(14, 22, "Total unfoldings from one vertex, names of up to two times. Down is time.", 14, INK, "start", True)
    s.line(14, foot, 40, foot, INK, 1.0)
    s.text(48, foot + 4, "a step along the graph (arrow: birth)", 11, INK, "start")
    s.line(270, foot, 296, foot, BLUE, 1.3)
    s.text(304, foot + 4, "a jump, in place of a repeat", 11, INK, "start")
    save(s, "figures/total/rules.svg", Int(max(width + 10, 520.0)), Int(foot + 20))
