"""One step with more than one smallest past: each set of events that is enough
for it, side by side. It is taken from every history up to G5: the one that
needs the fewest events in all, the earliest of those.

    mojo run -I mojo mojo/draw_trim.mojo
"""

from std.math import sqrt

from figures.render import save
from figures.scene import Scene, INK, BLUE, GREEN, ORANGE, PURPLE
from unfolding.causal import Causal

comptime LEVELS = 5
comptime COLUMN = 90.0
comptime TICK = 70.0
comptime HALF_W = 34.0
comptime HALF_H = 19.0
comptime TOP = 120.0
comptime PANEL = 500.0


def colour(level: Int) -> String:
    var all: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    return all[(level - 1) % len(all)]


def pick(q: Causal, smallest: List[List[List[Int]]]) raises -> Int:
    var best = -1
    var fewest = 0
    for i in q.in_time():
        if len(smallest[i]) < 2:
            continue
        var all = List[Int]()
        for set in smallest[i]:
            for f in set:
                if f not in all:
                    all.append(f)
        if best < 0 or len(all) < fewest:
            best = i
            fewest = len(all)
    if best < 0:
        raise Error("every event has one smallest past")
    return best


def arrow(mut s: Scene, x0: Float64, y0: Float64, x1: Float64, y1: Float64, color: String, width: Float64):
    """From the side of one box to the side of another."""
    var dx = x1 - x0
    var dy = y1 - y0
    var t = min(HALF_W / max(abs(dx), 1e-9), HALF_H / max(abs(dy), 1e-9))
    s.edge(x0 + dx * t, y0 + dy * t, x1 - dx * t, y1 - dy * t, 0, color, width, 6.0, "")


def panel(mut s: Scene, q: Causal, set: List[Int], shared: List[Bool], left: Float64) raises:
    """A column for each G, time down the page."""
    var x = List[Float64](length=len(q.events), fill=0.0)
    var y = List[Float64](length=len(q.events), fill=0.0)
    for i in set:
        x[i] = left + 40 + COLUMN * Float64(q.events[i].level - 1)
        y[i] = TOP + TICK * Float64(q.events[i].time)
    for i in set:
        ref e = q.events[i]
        # from the box that leads into the node left
        var graph = q.parent[e.graph] if e.jump else e.graph
        for k in range(len(q.made[graph][e.tail]) if i else 0):
            var m = q.made[graph][e.tail][k]
            if m in set:
                arrow(s, x[m], y[m], x[i], y[i], INK, 0.9)
                break
        if e.walked >= 0:
            arrow(s, x[e.walked], y[e.walked], x[i], y[i], colour(e.level), 1.6)
    for i in set:
        ref e = q.events[i]
        var names = q.names(i)
        var l = x[i] - HALF_W
        var r = x[i] + HALF_W
        var t = y[i] - HALF_H
        var b = y[i] + HALF_H
        s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), colour(e.level), 1.0 if shared[i] else 3.0, "7 4" if e.jump else "")
        s.text(x[i], y[i] - 2, names[0].replace(" ", ""), 9, colour(e.level))
        s.text(x[i], y[i] + 11, names[1].replace(" ", ""), 9, colour(e.level))


def main() raises:
    var q = Causal()
    q.every(LEVELS)
    var smallest = q.smallest()
    var step = pick(q, smallest)
    var shared = List[Bool](length=len(q.events), fill=True)
    for set in smallest[step]:
        for f in range(len(q.events)):
            shared[f] = shared[f] and f in set
    var names = q.names(step)

    var last = q.events[step].time
    var s = Scene()
    var width = PANEL * Float64(len(smallest[step])) + 40
    s.text(20, 28, String("Either set of events is enough for the step ", names[0], names[1]).replace(", ", ","), 17, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + TICK * Float64(t)
        s.line(50, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(14, at + 4, String("t = ", t), 12, INK, "start")
    for k in range(len(smallest[step])):
        var left = 40 + PANEL * Float64(k)
        ref set = smallest[step][k]
        s.text(left + 200, 56, String("way ", k + 1, ": ", len(set), " events"), 14, INK, "middle", True)
        for level in range(1, LEVELS + 1):
            s.text(left + 40 + COLUMN * Float64(level - 1), 78, String("G", level), 13, colour(level))
        panel(s, q, set, shared, left)

    var foot = TOP + TICK * Float64(last) + 50
    var notes: List[String] = [
        "Box: an edge [x][y] made by a step, or a jump (dashed). Thin: in every way (the necessary past). Thick: in this way only.",
        "Grey arrow: the walk must be at x (the step before). Colour arrow: the edge the step crosses must exist.",
        "Each way has all the last step needs, and nothing can be removed from it. Down is time.",
        "A walk that knows how it reached " + names[0].replace(" ", "") + " has only one of them.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, "build/figures/causal/trim.svg", Int(width), Int(foot + 80))
    for set in smallest[step]:
        print(len(set), "events")
