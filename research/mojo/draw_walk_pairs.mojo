"""Random walks of the total unfolding (docs/total-unfolding.md, "Random walks"):
an example pair, and how fast two walks' clocks and places drift apart.

    mojo run -I mojo mojo/draw_walk_pairs.mojo

Every step of a walk is one of its open moves, chosen evenly. The distances are
searched in the total unfolding cut at their last step, which takes a minute or two.
"""

from std.random import seed

from figures.plot import Plot, key
from figures.render import save
from figures.scene import Scene, INK, BLUE, GREEN
from figures.walk_pair import draw_walk_pair, SHOWN
from unfolding.lazy import walk
from unfolding.merged import merged_to
from unfolding.pairs import clock_gaps, distances, mean, percentile, fit, Line
from unfolding.total import time

comptime EXAMPLE = 16
"""Steps of the example pair."""
comptime PAIRS = 20000
comptime CLOCK_STEPS = 24
comptime DISTANCE_STEPS = 16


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
    var gaps = clock_gaps(PAIRS, CLOCK_STEPS)
    var jumps = mean(gaps.jumps)
    var times = mean(gaps.times)
    var first = CLOCK_STEPS // 2
    var j = fit(jumps, first)
    var c = fit(times, first)
    for pair in [("jumps", j.copy(), fit(jumps, first, 0.5)), ("time", c.copy(), fit(times, first, 0.5))]:
        print(pair[0], "apart:", formula(pair[1]), "off by", pair[1].error, "| against sqrt(t), off by", pair[2].error)

    var s = Scene()
    s.text(20, 26, "Two walks' clocks drift apart in proportion to the steps", 18, INK, "start", True)
    s.text(20, 46, String("Mean gap over ", PAIRS, " pairs of random walks."), 12, INK, "start")
    var p = Plot(60, 390, 22, 100, CLOCK_STEPS, 3)
    p.axes(s, 1, "Gap")
    p.curve(s, jumps, BLUE, 2.6)
    p.curve(s, times, GREEN, 2.6)
    trend(s, p, j, first, INK)
    trend(s, p, c, first, INK)
    key(s, 20, 460, "jumps made (which graph G a walk is in)", BLUE, 2.6)
    key(s, 320, 460, "label time (opens when a walk steps back)", GREEN, 2.6)
    key(s, 20, 482, String("fits over steps ", first, " to ", CLOCK_STEPS, ": jumps ", formula(j), ", time ", formula(c)), INK, 1.2, "7 4")
    save(s, path, 640, 500)


def draw_distance(path: String) raises:
    var g = merged_to(DISTANCE_STEPS)
    print("cut at time", DISTANCE_STEPS, ":", g.labels, "labels,", g.edges, "edges,", g.graphs, "graphs")
    seed(11)
    var counts = distances(g, PAIRS, DISTANCE_STEPS)
    var middle = mean(counts)
    var first = DISTANCE_STEPS // 2
    var line = fit(middle, first)
    print("distance:", formula(line), "off by", line.error, "| against sqrt(t), off by", fit(middle, first, 0.5).error)

    var s = Scene()
    s.text(20, 26, "Two walks move apart at about half an edge a step", 18, INK, "start", True)
    s.text(20, 46, String("Shortest distance in the total unfolding, over ", PAIRS, " pairs of random walks."), 12, INK, "start")
    var p = Plot(60, 400, 32, 26, DISTANCE_STEPS, 12)
    p.axes(s, 2, "Edges")
    p.curve(s, middle, INK, 2.6)
    p.curve(s, percentile(counts, 10), INK, 1.0, "2 3")
    p.curve(s, percentile(counts, 90), INK, 1.0, "2 3")
    trend(s, p, line, first, BLUE)
    key(s, 20, 470, "mean", INK, 2.6)
    key(s, 140, 470, "10th and 90th percentile", INK, 1.0, "2 3")
    key(s, 360, 470, String("fit: ", formula(line)), BLUE, 1.2, "7 4")
    save(s, path, 600, 488)


def main() raises:
    draw_walk_pair(example(), "figures/total/walk-pair.svg")
    draw_clocks("figures/total/walk-clocks.svg")
    draw_distance("figures/total/walk-distance.svg")
