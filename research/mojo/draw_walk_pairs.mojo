"""Two walks of the total unfolding (docs/total-unfolding.md, "Random walks"):
one pair drawn over the unfolding, and how far apart two walks get.

    mojo run -I mojo mojo/draw_walk_pairs.mojo

Every step of a walk is one of its open moves, chosen evenly. The distances are
searched in the total unfolding cut at time 16, which takes a minute or two.
"""

from std.random import seed

from figures.scene import Scene, INK, BLUE, ORANGE, PURPLE, GREEN
from figures.render import save
from unfolding.lazy import Walker
from unfolding.merged import Merged, merged_to, mask, distance
from unfolding.total import Level, total_unfolding, list_text, time

comptime STEPS = 16
comptime PAIRS = 20000
comptime Label = List[Int]


def pair() -> List[List[Label]]:
    """The two walks first drawn, each step an even choice."""
    var one: List[Label] = [
        Label(), [1], [2], [2, 3], [2, 4], [2, 4, 5], [2, 3, 6], [2, 3, 6, 7], [2, 3, 6, 7, 8],
        [2, 4, 7, 8, 9], [2, 4, 7, 9, 10], [2, 4, 7, 9, 11], [2, 4, 7, 9, 11, 12],
        [2, 4, 7, 9, 11, 13], [2, 4, 7, 9, 11, 13, 14], [2, 4, 7, 9, 11, 12, 15],
        [2, 4, 7, 9, 11, 12, 16]]
    var two: List[Label] = [
        Label(), [1], [2], [2, 3], [1, 4], [1, 5], [1, 5, 6], [1, 4, 7], [1, 4, 7, 8],
        [1, 4, 8, 9], [1, 4, 8, 9, 10], [1, 4, 8, 9, 11], [1, 4, 8, 9, 11, 12],
        [1, 4, 8, 9, 10, 13], [1, 4, 8, 9, 10, 13, 14], [1, 4, 7, 8, 11, 14, 15],
        [1, 4, 7, 8, 11, 14, 15, 16]]
    return [one^, two^]


def parent(l: Label) -> Label:
    var out = l.copy()
    _ = out.pop()
    return out^


def born_back(a: Label, b: Label) -> Bool:
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            return b[i] < a[i]
    return False


def arrow(mut s: Scene, a: Label, b: Label, xa: Float64, ya: Float64, xb: Float64, yb: Float64,
          colour: String, width: Float64, opacity: Float64, head: Float64):
    """An edge drawn the way it was born; a jump, which adds an entry, dashed."""
    var dash = String("6 4") if len(a) != len(b) else String("")
    if born_back(a, b):
        s.edge(xb, yb, xa, ya, 6, colour, width, head, dash, opacity)
    else:
        s.edge(xa, ya, xb, yb, 6, colour, width, head, dash, opacity)


def among(a: Label, many: List[Label]) -> Bool:
    for x in many:
        if mask(x) == mask(a):
            return True
    return False


def replay(labels: List[Label]) raises:
    """Raises unless these are the nodes of a walk, one move apart."""
    var w = Walker()
    for t in range(1, len(labels)):
        var open = w.moves()
        var found = False
        for i in range(len(open) + 1):
            var up = i == len(open)
            if up == (len(labels[t]) > len(labels[t - 1])):
                var next = w.label()
                if up:
                    next.append(time(next) + 1)
                    found = list_text(next) == list_text(labels[t])
                else:
                    found = list_text(w.label_of(open[i])) == list_text(labels[t])
                if found:
                    w.take(open, i)
                    break
        if not found:
            raise Error("not a walk at step " + String(t))


def draw_pair(path: String) raises:
    """The two walks over the total unfolding to label length 3."""
    var walks = pair()
    replay(walks[0])
    replay(walks[1])
    var levels = total_unfolding(4)
    var tall = 62.0
    var top = 108.0
    var wide = 84.0
    var x = List[List[Float64]]()
    var order = List[List[Int]]()
    var heads = List[Float64]()
    var left = 80.0
    for k in range(4):
        ref level = levels[k]
        var col = List[Int]()
        var columns = 1
        for w in level.words:
            if k == 0:
                col.append(0)
                continue
            col.append(order[k - 1][levels[k - 1].find(parent(w))])
            columns = levels[k - 1].size()
        var rank = List[Int]()
        var xs = List[Float64]()
        for a in range(level.size()):
            var t = time(level.words[a])
            var before = 0
            for b in range(level.size()):
                var u = time(level.words[b])
                if u < t or (u == t and col[b] < col[a]):
                    before += 1
            rank.append(before)
            xs.append(left + wide * Float64(col[a]))
        order.append(rank^)
        x.append(xs^)
        heads.append(left + wide * Float64(columns - 1) / 2)
        left += wide * Float64(columns - 1) + 100

    var band = 190.0
    var first = left + 40
    var width = first + band * 4 + 230

    def place(w: Label, i: Int) raises {imm} -> Float64:
        if len(w) < 4:
            return x[len(w)][levels[len(w)].find(w)]
        return first + band * Float64(len(w) - 4) + (0.0 if i == 0 else 40.0)

    def row(t: Int) {imm} -> Float64:
        return top + tall * Float64(t)

    var s = Scene()
    var foot = row(STEPS) + 34
    s.text(20, 26, "Two walks of the total unfolding, 16 steps each. Down is time, one row per step.", 18, INK, "start", True)
    for t in range(STEPS + 1):
        s.line(52, row(t), width - 10, row(t), INK, 0.4, "1 5", 0.3)
        s.text(16, row(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(9):
        var at = heads[k] if k < 4 else first + band * Float64(k - 4) + 20
        s.text(at, 62, String("length ", k), 13)
        s.text(at, 78, String("in G", k + 1), 11)
    s.line(first - 45, 52, first - 45, row(STEPS) + 10, INK, 0.8, "2 4", 0.7)

    var start: List[Label] = [Label(), [1], [2], [2, 3]]
    for k in range(4):
        ref level = levels[k]
        for e in range(len(level.from_) if k < 3 else 0):
            var a = level.words[level.from_[e]].copy()
            var b = levels[k + 1].words[level.to[e]].copy()
            arrow(s, a, b, x[k][level.from_[e]], row(time(a)), x[k + 1][level.to[e]], row(time(b)), INK, 0.8, 0.35, 5.0)
        for e in range(len(level.tail)):
            var a = level.words[level.tail[e]].copy()
            var b = level.words[level.head[e]].copy()
            arrow(s, a, b, x[k][level.tail[e]], row(time(a)), x[k][level.head[e]], row(time(b)), INK, 0.8, 0.35, 5.0)
        for a in range(level.size()):
            var y = row(time(level.words[a]))
            s.circle(x[k][a], y, 4, INK, 0.8)
            # the walks write their own names in colour
            var named = among(level.words[a], walks[0]) or among(level.words[a], walks[1])
            if not named or among(level.words[a], start):
                s.text(x[k][a] + 6, y - 5, list_text(level.words[a]), 8, INK, "start")

    var colour: List[String] = [BLUE, ORANGE]
    var shared = len(start)
    for i in range(2):
        ref walk = walks[i]
        for t in range(STEPS):
            var off = (-2.5 if i == 0 else 2.5) if t + 1 < shared else 0.0
            arrow(s, walk[t], walk[t + 1], place(walk[t], i) + off, row(t), place(walk[t + 1], i) + off, row(t + 1),
                  colour[i], 2.4, 1.0, 9.0)
    for i in range(2):
        ref walk = walks[i]
        for t in range(STEPS + 1):
            var both = t < shared
            if both and i == 1:
                continue
            var px = place(walk[t], i)
            var c = String(INK) if both else colour[i]
            s.circle(px, row(t), 6, c, 2.6 if t == 0 else 2.0)
            if both:
                continue
            if i == 0:
                s.text(px - 8, row(t) + 16, list_text(walk[t]), 11, c, "end", True)
            else:
                s.text(px + 8, row(t) - 7, list_text(walk[t]), 11, c, "start", True)

    s.line(20, foot, 56, foot, BLUE, 2.4)
    s.text(64, foot + 4, "walk 1", 13, INK, "start")
    s.line(130, foot, 166, foot, ORANGE, 2.4)
    s.text(174, foot + 4, "walk 2 (they share the first three steps)", 13, INK, "start")
    s.line(450, foot, 486, foot, INK, 2.0, "6 4")
    s.text(494, foot + 4, "dashed: a jump", 13, INK, "start")
    s.line(620, foot, 656, foot, INK, 0.8, "", 0.45)
    s.text(664, foot + 4, "faint: the whole total unfolding, lengths 0 to 3", 13, INK, "start")
    s.text(20, foot + 26, "Right of the dotted line only the two walks are drawn, and columns there are not coordinates.", 13, INK, "start")
    s.text(20, foot + 46, "Arrows point at birth (the first entry that differs increases). A walk is read downwards.", 13, INK, "start")
    save(s, path, Int(width), Int(foot + 64))


@fieldwise_init
struct Spread(Copyable, Movable):
    """One quantity over many pairs, step by step."""

    var mean: List[Float64]
    var low: List[Float64]
    """The 10th percentile."""
    var high: List[Float64]
    """The 90th percentile."""


def spread(counts: List[List[Int]]) -> Spread:
    """`counts[t][v]`: the pairs with value v after t steps."""
    var mean = List[Float64]()
    var low = List[Float64]()
    var high = List[Float64]()
    for t in range(len(counts)):
        var total = 0
        var sum = 0
        for v in range(len(counts[t])):
            total += counts[t][v]
            sum += v * counts[t][v]
        mean.append(Float64(sum) / Float64(total))
        var seen = 0
        var a = -1
        var b = -1
        for v in range(len(counts[t])):
            seen += counts[t][v]
            if a < 0 and 10 * seen >= total:
                a = v
            if b < 0 and 10 * seen >= 9 * total:
                b = v
        low.append(Float64(a))
        high.append(Float64(b))
    return Spread(mean^, low^, high^)


struct Panel(Copyable, Movable):
    var left: Float64
    var floor: Float64
    """The y of the value 0."""
    var step: Float64
    var unit: Float64

    def __init__(out self, left: Float64, floor: Float64, step: Float64, unit: Float64):
        self.left = left
        self.floor = floor
        self.step = step
        self.unit = unit

    def x(self, t: Int) -> Float64:
        return self.left + self.step * Float64(t)

    def y(self, v: Float64) -> Float64:
        return self.floor - self.unit * v

    def axes(self, mut s: Scene, low: Int, high: Int, every: Int, title: String):
        for v in range(low, high + 1, every):
            s.line(self.left, self.y(Float64(v)), self.x(STEPS), self.y(Float64(v)), INK, 0.4, "1 5", 0.5)
            s.text(self.left - 8, self.y(Float64(v)) + 4, String(v), 11, INK, "end")
        for t in range(0, STEPS + 1, 2):
            s.text(self.x(t), self.y(Float64(low)) + 18, String(t), 11)
        s.text(self.x(STEPS // 2), self.y(Float64(low)) + 34, "step", 12)
        s.text(self.left - 20, self.y(Float64(high)) - 14, title, 13, INK, "start", True)

    def curve(self, mut s: Scene, values: List[Float64], colour: String, width: Float64, dash: String = "", dots: Bool = False):
        for t in range(len(values) - 1):
            s.line(self.x(t), self.y(values[t]), self.x(t + 1), self.y(values[t + 1]), colour, width, dash)
        if dots:
            for t in range(len(values)):
                s.circle(self.x(t), self.y(values[t]), 2.5, colour, 1.6)


def draw_apart(g: Merged, path: String) raises:
    var far = List[List[Int]]()
    var jumps = List[List[Int]]()
    var clocks = List[List[Int]]()
    for _ in range(STEPS + 1):
        far.append(List[Int](length=2 * STEPS + 1, fill=0))
        jumps.append(List[Int](length=STEPS + 1, fill=0))
        clocks.append(List[Int](length=STEPS + 1, fill=0))
    seed(11)
    for _ in range(PAIRS):
        var a = Walker()
        var b = Walker()
        for t in range(STEPS + 1):
            if t:
                a.step()
                b.step()
            var u = a.label()
            var v = b.label()
            var d = distance(g, mask(u), mask(v))
            if d < 0:
                raise Error("no path between " + list_text(u) + " and " + list_text(v))
            far[t][d] += 1
            jumps[t][abs(len(u) - len(v))] += 1
            clocks[t][abs(time(u) - time(v))] += 1
    var apart = spread(far)
    var drift = spread(jumps)
    var late = spread(clocks)

    var walks = pair()
    var mine = List[Float64]()
    var lead = List[Float64]()
    var time_lead = List[Float64]()
    for t in range(STEPS + 1):
        mine.append(Float64(distance(g, mask(walks[0][t]), mask(walks[1][t]))))
        lead.append(Float64(len(walks[1][t]) - len(walks[0][t])))
        time_lead.append(Float64(time(walks[1][t]) - time(walks[0][t])))

    print("step  distance(mean, 10%, 90%)  jumps apart(mean, 90%)  times apart(mean)  the pair: distance, jumps, time")
    for t in range(STEPS + 1):
        print(t, apart.mean[t], apart.low[t], apart.high[t], drift.mean[t], drift.high[t], late.mean[t], mine[t], lead[t], time_lead[t])

    var s = Scene()
    s.text(20, 26, "How far apart two walks get", 18, INK, "start", True)
    s.text(20, 46, String(PAIRS, " pairs of walks, each step an even choice among the open moves, and the pair drawn before."), 12, INK, "start")
    var d = Panel(60, 400, 26, 26)
    d.axes(s, 0, 12, 2, "Shortest distance, in edges")
    d.curve(s, apart.mean, INK, 2.6)
    d.curve(s, apart.low, INK, 1.0, "5 4")
    d.curve(s, apart.high, INK, 1.0, "5 4")
    d.curve(s, mine, PURPLE, 1.8, "", True)
    var j = Panel(560, 348, 26, 52)
    j.axes(s, -1, 5, 1, "Clock drift")
    j.curve(s, drift.mean, INK, 2.6)
    j.curve(s, drift.high, INK, 1.0, "5 4")
    j.curve(s, late.mean, GREEN, 2.0, "2 3")
    j.curve(s, lead, PURPLE, 1.8, "", True)

    var y = 470.0
    s.line(20, y, 52, y, INK, 2.6)
    s.text(60, y + 4, "all pairs: mean", 12, INK, "start")
    s.line(200, y, 232, y, INK, 1.0, "5 4")
    s.text(240, y + 4, "10th and 90th percentile (drift: 90th only)", 12, INK, "start")
    s.line(560, y, 592, y, PURPLE, 1.8)
    s.circle(576, y, 2.5, PURPLE, 1.6)
    s.text(600, y + 4, "the pair drawn before (drift: walk 2 minus walk 1)", 12, INK, "start")
    s.line(20, y + 22, 52, y + 22, GREEN, 2.0, "2 3")
    s.text(60, y + 26, "all pairs: mean gap in label time. It opens only when a walk steps back in time; the drawn pair's stays 0.", 12, INK, "start")
    s.text(20, y + 48, "Clock drift: the difference in jumps made (its size, over all pairs), that is, in which graph G each walk is. Distance: in the total unfolding, edges either way.", 12, INK, "start")
    save(s, path, 1000, Int(y + 66))


def main() raises:
    draw_pair("figures/total/walk-pair.svg")
    var g = merged_to(STEPS)
    print("cut at time", STEPS, ":", g.labels, "labels,", g.edges, "edges,", g.graphs, "graphs")
    draw_apart(g, "figures/total/walk-distance.svg")
