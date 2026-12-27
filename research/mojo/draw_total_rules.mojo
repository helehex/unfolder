"""The merged total unfoldings of six rules, side by side (docs/total-unfolding-rules.md).

    mojo run -I mojo -I experiments mojo/draw_total_rules.mojo

Down is time, the same in every panel. A node's column is the node of the
previous level that it is named after, so a jump goes straight down. Above each
panel: what a walk may do, and the size of the k-th graph G_k of the rule's
history rooted at the origin (docs/total-unfolding-rules.md has the sources).
"""

from figures.scene import Scene, INK, BLUE
from figures.render import save
from unfolding.total import Level, time
from total_rules import total, total_no_stay, KEPT, VERTEX, LOOPS, EDGE, ARC

comptime WIDE = 34.0
comptime TALL = 40.0
comptime TOP = 160.0
comptime SLOT = 188.0
comptime R = 4.0


def born_back(a: List[Int], b: List[Int]) -> Bool:
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            return b[i] < a[i]
    return False


def panel(mut s: Scene, levels: List[Level], first: Int, middle: Float64) raises:
    """Levels `first` .. 2, centred on x = middle."""
    var columns_in_all = 1 + (levels[1].size() if len(levels) > 2 else 0)
    if first == 0:
        columns_in_all += 1
    var left = middle - WIDE * Float64(columns_in_all - 1) / 2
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


def main() raises:
    var s = Scene()
    var panels: List[List[Level]] = [
        total(KEPT, 2), total(VERTEX, 2), total_no_stay(2),
        total(LOOPS, 2), total(EDGE, 2), total(ARC, 2),
    ]
    var titles: List[String] = [
        "arrows kept", "current rule", "no stays", "loops closed", "no edge twice", "no arrow twice",
    ]
    # what a walk may do: two lines each
    var may: List[String] = [
        "follows arrows only,", "no node twice",
        "any edge, either way,", "no node twice",
        "as the current rule, but", "it may not stay put",
        "arrows kept; a repeat also", "adds an arrow back",
        "nodes may repeat,", "no edge twice",
        "nodes may repeat, each", "edge once each way",
    ]
    # the size of G_k, and how that is known
    var size: List[String] = [
        "|G_k| = 2^(k−1)", "proved, Lean",
        "0.121 ≤ c ≤ 0.150", "computed and by hand",
        "0.081 ≤ c ≤ 0.093", "computed and by hand",
        "|G_k| = F(2k−1)", "proved by hand",
        "0.121 ≤ c < 1", "by inclusion",
        "c ≈ 0.97345", "0.95 < c < 1 proved",
    ]
    var deepest = 0
    for p in panels:
        for level in p:
            for w in level.words:
                deepest = max(deepest, time(w))
    var width = 60 + SLOT * Float64(len(panels))
    for i in range(len(panels)):
        var middle = 60 + SLOT * (Float64(i) + 0.5)
        panel(s, panels[i], 1 if i == 2 else 0, middle)
        s.text(middle, 52, titles[i], 13, INK, "middle", True)
        s.text(middle, 70, may[2 * i], 11)
        s.text(middle, 84, may[2 * i + 1], 11)
        s.text(middle, 108, size[2 * i], 12, BLUE)
        s.text(middle, 123, size[2 * i + 1], 10)
    for t in range(deepest + 1):
        var h = TOP + TALL * Float64(t)
        s.line(44, h, width, h, INK, 0.4, "1 5", 0.35)
        s.text(14, h + 4, String("t = ", t), 10, INK, "start")
    var foot = TOP + TALL * Float64(deepest) + 34
    s.text(14, 22, "Total unfoldings from one vertex, their walks merged by label (up to two times). Down is time.", 14, INK, "start", True)
    s.line(14, foot, 40, foot, INK, 1.0)
    s.text(48, foot + 4, "a step along the graph (arrow: birth)", 11, INK, "start")
    s.line(270, foot, 296, foot, BLUE, 1.3)
    s.text(304, foot + 4, "a jump, in place of a repeat", 11, INK, "start")
    s.text(14, foot + 24, "Every walk starts at the root; unless said, it may also stay at a node (a stay is then a repeat or a used edge).", 11, INK, "start")
    s.text(14, foot + 40, "|G_k|: nodes of the k-th graph, rooted at the origin. c = lim log2 |G_k| / 2^k, so c > 0 means doubly exponential. F: Fibonacci numbers.", 11, INK, "start")
    save(s, "figures/total/rules.svg", Int(max(width + 10, 520.0)), Int(foot + 56))
