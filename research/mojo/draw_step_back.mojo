"""Example walks that step between levels (docs/walks/higher-order.md, section 2).

Run from research/:

    mojo run -I mojo -I experiments mojo/draw_step_back.mojo
"""

from std.math import sqrt
from figures.scene import Scene, INK, ORANGE, BLUE, PURPLE
from figures.render import save
from unfolding.repeats import unfold, Adj
from step_back import Tower, ANY, CLOCK


def f(x: Int) -> Float64:
    return Float64(x)


def search(
    mut t: Tower, mut walk: List[Int], mut times: List[Int], alone: List[List[Bool]],
    left: Int, high: Int, mut best: List[Int], mut best_times: List[Int],
):
    """The shortest walk of at most `left` more moves that goes up, comes back
    and ends at a time no walk staying below has."""
    var x = walk[len(walk) - 1]
    var now = times[len(times) - 1]
    var went_up = False
    for y in walk:
        if y >= t.below:
            went_up = True
    if went_up and x < t.below and (now >= len(alone[x]) or not alone[x][now]):
        if len(best) == 0 or len(walk) < len(best):
            best = walk.copy()
            best_times = times.copy()
        return
    if left == 0:
        return
    for i in range(len(t.adj[x]) + len(t.join[x])):
        var switch = i >= len(t.adj[x])
        var y = t.join[x][i - len(t.adj[x])] if switch else t.adj[x][i]
        var then = now + (t.cost if switch else 1)
        if y in walk or not t.allowed(y, then, high):
            continue
        walk.append(y)
        times.append(then)
        search(t, walk, times, alone, left - 1, max(high, t.depth[y]), best, best_times)
        _ = walk.pop()
        _ = times.pop()


def panel(mut s: Scene, top: Float64, cost: Int, rule: Int, title: String, note: String) raises:
    var point: Adj = [List[Int]()]
    var two = unfold(point, 0, 1)
    var three = unfold(two.graph, 0, 1)  # the lower level, G3
    var four = unfold(three.graph, 0, 1)  # the upper level, G4
    var tower = Tower(three.graph, False, cost, rule)
    var n = len(three.graph)

    var x = List[Float64]()
    var y = List[Float64]()
    for i in range(n):
        x.append(70.0 + 70.0 * f(three.vertex[i]))
        y.append(top + 70.0 + 56.0 * f(three.depth[i]))
    for i in range(len(four.graph)):
        x.append(260.0 + 66.0 * f(four.vertex[i]))
        y.append(top + 70.0 + 56.0 * f(four.depth[i]))

    s.text(20, top + 16, title, 14, INK, "start", True)
    s.text(20, top + 34, note, 12, INK, "start")
    s.text(105, top + 52, "G3, below", 12)
    s.text(392, top + 52, "G4, above", 12)
    for a in range(len(x)):
        for b in tower.adj[a]:
            if a < b:
                s.edge(x[a], y[a], x[b], y[b], 8, INK, 0.8, 0.0, "", 0.4)

    var walk: List[Int] = [0]
    var times: List[Int] = [0]
    if rule == CLOCK and cost == 1:
        # as far as such a walk gets: two steps below, then up, and no way on
        var v = three.graph[0][0] if three.depth[three.graph[0][0]] == 1 else three.graph[0][1]
        for w in three.graph[0]:
            if len(three.graph[w]) > 1:
                v = w
        walk.append(v)
        times.append(1)
        var up = -1
        for u in tower.join[v]:
            if tower.depth[u] == 2:
                up = u
        if up < 0:
            raise Error("no node to step up to")
        walk.append(up)
        times.append(2)
        for w in tower.adj[up]:
            if tower.allowed(w, 3, 2):
                raise Error("the walk can go on above")
    else:
        var below = Tower(three.graph, False, cost, rule)
        for i in range(len(below.join)):
            below.join[i] = List[Int]()
        below.visit(0, 0, 0)
        var alone = below.seen.copy()
        var best = List[Int]()
        var best_times = List[Int]()
        search(tower, walk, times, alone, 9, 0, best, best_times)
        if len(best) == 0:
            raise Error("no walk that returns with a new time")
        walk = best.copy()
        times = best_times.copy()

    for i in range(len(walk) - 1):
        var a = walk[i]
        var b = walk[i + 1]
        var switch = (a < n) != (b < n)
        var color = ORANGE if switch else (BLUE if a < n else PURPLE)
        if switch and y[a] == y[b] and y[a] > top + 70:
            # bow under the nodes in between
            var cx = (x[a] + x[b]) / 2
            var cy = y[a] + 48
            var dx = x[b] - cx
            var dy = y[b] - cy
            var len = sqrt(dx * dx + dy * dy)
            var ex = x[b] - 8 * dx / len
            var ey = y[b] - 8 * dy / len
            var from_x = x[a] + 8 * (cx - x[a]) / len
            var from_y = y[a] + 8 * (cy - y[a]) / len
            s.path(String("M ", from_x, " ", from_y, " Q ", cx, " ", cy, " ", ex, " ", ey), color, 1.8, "5 3")
            s.head(ex, ey, dx / len, dy / len, color, 7.0)
        else:
            s.edge(x[a], y[a], x[b], y[b], 8, color, 1.8, 7.0, "5 3" if switch else "")
    for a in range(len(x)):
        # dead: born with no child, so no neighbour is deeper
        var dead = True
        for b in tower.adj[a]:
            var deeper = three.depth[b] > three.depth[a] if a < n else four.depth[b - n] > four.depth[a - n]
            if deeper:
                dead = False
        s.circle(x[a], y[a], 8, INK, 2.8 if a == 0 or a == n else 1.2, "", dead)
    # the time at which the walk stands on each of its nodes
    for i in range(len(walk)):
        s.label(x[walk[i]], y[walk[i]], String(times[i]), 8)


def main() raises:
    var s = Scene()
    s.text(20, 22, "Walks that step between levels", 16, INK, "start", True)
    panel(s, 40, 1, CLOCK, "depth is the time, switching costs a step", "the walk goes up onto a dead end: it can never come back")
    panel(s, 330, 0, CLOCK, "depth is the time, switching is free", "goes up, walks, comes down at a new time")
    panel(s, 620, 1, ANY, "any depth, switching costs a step", "goes up, walks either way, comes down at a new time")
    s.line(20, 930, 52, 930, BLUE, 1.8)
    s.text(60, 934, "step below", 12, INK, "start")
    s.line(160, 930, 192, 930, PURPLE, 1.8)
    s.text(200, 934, "step above", 12, INK, "start")
    s.line(300, 930, 332, 930, ORANGE, 1.8, "5 3")
    s.text(340, 934, "switch level", 12, INK, "start")
    s.text(20, 956, "A number is the time at which the walk stands on that node.", 12, INK, "start")
    s.dead_key(430, 934, "dead: no child", 12)
    save(s, "figures/higher/step_back.svg", 580, 972)
