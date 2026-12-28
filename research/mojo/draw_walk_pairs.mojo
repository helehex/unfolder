"""Random walks of the total unfolding (docs/total-unfolding.md, "Random walks"):
an example pair, and how fast two walks' clocks and places drift apart.

    mojo run -I mojo mojo/draw_walk_pairs.mojo

Every step of a walk is one of its open moves, chosen evenly. The distances are
searched in the total unfolding cut at their last step, built from its edge rule.
"""

from std.random import seed

from figures.plot import Plot, key
from figures.render import save
from figures.scene import Scene, INK, BLUE, GREEN
from figures.walk_pair import draw_walk_pair, SHOWN
from unfolding.lazy import walk
from unfolding.merged import by_rule
from unfolding.pairs import clock_gaps, distances, mean, percentile, fit, Line
from unfolding.total import time

comptime EXAMPLE = 16
"""Steps of the example pair."""
comptime PAIRS = 20000
comptime STEPS = 20
"""Steps of the drifts."""


def steps_back_in_view(labels: List[List[Int]]) -> Bool:
    """Steps back in time where the figure draws true coordinates."""
    for t in range(1, len(labels)):
        if len(labels[t]) < SHOWN and time(labels[t]) < time(labels[t - 1]):
            return True
    return False


def example() raises -> List[List[List[Int]]]:
    """The first random pair in which a walk steps back in time, in view."""
    seed(1)
    while True:
        var a = walk(EXAMPLE)
        var b = walk(EXAMPLE)
        if steps_back_in_view(a) or steps_back_in_view(b):
            return [a^, b^]


def two_places(x: Float64) -> String:
    var n = Int(abs(x) * 100 + 0.5)
    return String("-" if x < 0 else "", n // 100, ".", n // 10 % 10, n % 10)


def formula(line: Line) -> String:
    return String(two_places(line.slope), " t ", "+ " if line.start >= 0 else "− ", two_places(abs(line.start)))


def trend(mut s: Scene, p: Plot, line: Line, first: Int, colour: String):
    """The fitted line, over the steps it was fitted to."""
    s.line(p.x(Float64(first)), p.y(line.at(Float64(first))), p.x(Float64(p.steps)), p.y(line.at(Float64(p.steps))), colour, 1.2, "7 4")


def draw_clocks(path: String) raises:
    seed(11)
    var gaps = clock_gaps(PAIRS, STEPS)
    var jumps = mean(gaps.jumps)
    var times = mean(gaps.times)
    var first = STEPS // 2
    var j = fit(jumps, first)
    var c = fit(times, first)
    for pair in [("jumps", j.copy(), fit(jumps, first, 0.5)), ("time", c.copy(), fit(times, first, 0.5))]:
        print(pair[0], "apart:", formula(pair[1]), "off by", pair[1].error, "| against sqrt(t), off by", pair[2].error)

    var s = Scene()
    s.text(20, 26, "Clock drift between two typical walks", 18, INK, "start", True)
    s.text(20, 46, String("Mean gap over ", PAIRS, " pairs of random walks."), 12, INK, "start")
    var p = Plot(60, 290, 26, 100, STEPS, 2)
    p.axes(s, 1, "Gap")
    p.curve(s, jumps, BLUE, 2.6)
    p.curve(s, times, GREEN, 2.6)
    trend(s, p, j, first, INK)
    trend(s, p, c, first, INK)
    key(s, 20, 360, "jumps made (which graph G a walk is in)", BLUE, 2.6)
    key(s, 320, 360, "label time (opens when a walk steps back)", GREEN, 2.6)
    key(s, 20, 382, String("fits over steps ", first, " to ", STEPS, ": jumps ", formula(j), ", time ", formula(c)), INK, 1.2, "7 4")
    save(s, path, 640, 400)


def draw_distance(path: String) raises:
    var g = by_rule(STEPS)
    print("cut at time", STEPS, ":", g.labels, "labels,", g.edges, "edges")
    seed(11)
    var counts = distances(g, PAIRS, STEPS)
    var middle = mean(counts)
    var first = STEPS // 2
    var line = fit(middle, first)
    print("distance:", formula(line), "off by", line.error, "| against sqrt(t), off by", fit(middle, first, 0.5).error)

    var s = Scene()
    s.text(20, 26, "Spatial drift between two typical walks", 18, INK, "start", True)
    s.text(20, 46, String("Shortest distance in the total unfolding, over ", PAIRS, " pairs of random walks."), 12, INK, "start")
    var p = Plot(60, 420, 26, 26, STEPS, 14)
    p.axes(s, 2, "Edges")
    p.curve(s, middle, INK, 2.6)
    p.curve(s, percentile(counts, 10), INK, 1.0, "2 3")
    p.curve(s, percentile(counts, 90), INK, 1.0, "2 3")
    trend(s, p, line, first, BLUE)
    key(s, 20, 490, "mean", INK, 2.6)
    key(s, 140, 490, "10th and 90th percentile", INK, 1.0, "2 3")
    key(s, 360, 490, String("fit: ", formula(line)), BLUE, 1.2, "7 4")
    save(s, path, 600, 508)


def main() raises:
    var walks = example()
    draw_walk_pair(walks, "figures/total/walk-pair.svg")
    draw_walk_pair(walks, "figures/total/walk-pair-causal.svg", True)
    draw_clocks("figures/total/walk-clocks.svg")
    draw_distance("figures/total/walk-distance.svg")
