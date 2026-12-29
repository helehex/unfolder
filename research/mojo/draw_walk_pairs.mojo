"""Random walks of the total unfolding (docs/rule/total-unfolding.md, "Random walks"):
an example pair, and how fast two walks' clocks and places drift apart.

    mojo run -I mojo mojo/draw_walk_pairs.mojo

Every step of a walk is one of its open moves, chosen evenly. The distances are
searched in the total unfolding cut at their last step, built from its edge rule.
"""

from std.random import seed

from figures.plot import Plot, key
from figures.render import save
from figures.scene import Scene, INK, BLUE
from figures.walk_pair import draw_walk_pair
from unfolding.lazy import walk
from unfolding.merged import by_rule
from unfolding.pairs import clock_gaps, distances, mean, percentile, fit, Line

comptime EXAMPLE = 16
"""Steps of the example pair."""
comptime PAIRS = 20000
comptime STEPS = 20
"""Steps of the drifts."""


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
    var jumps = mean(clock_gaps(PAIRS, STEPS))
    var first = STEPS // 2
    var line = fit(jumps, first)
    print("jumps apart:", formula(line), "off by", line.error, "| against sqrt(t), off by", fit(jumps, first, 0.5).error)

    var s = Scene()
    s.text(20, 26, "Clock drift between two typical walks", 18, INK, "start", True)
    s.text(20, 46, String("Mean difference in jumps made, over ", PAIRS, " pairs of random walks."), 12, INK, "start")
    var p = Plot(60, 290, 26, 100, STEPS, 2)
    p.axes(s, 1, "Gap")
    p.curve(s, jumps, BLUE, 2.6)
    trend(s, p, line, first, INK)
    key(s, 20, 360, "jumps apart (which graph G a walk is in)", BLUE, 2.6)
    key(s, 320, 360, String("fit: ", formula(line)), INK, 1.2, "7 4")
    s.text(20, 386, "Time is the number of moves, so the walks' times never differ.", 12, INK, "start")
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
    var p = Plot(60, 450, 26, 26, STEPS, 14)
    p.axes(s, 2, "Edges")
    p.curve(s, middle, INK, 2.6)
    p.curve(s, percentile(counts, 10), INK, 1.0, "2 3")
    p.curve(s, percentile(counts, 90), INK, 1.0, "2 3")
    trend(s, p, line, first, BLUE)
    key(s, 20, 520, "mean", INK, 2.6)
    key(s, 140, 520, "10th and 90th percentile", INK, 1.0, "2 3")
    key(s, 360, 520, String("fit: ", formula(line)), BLUE, 1.2, "7 4")
    save(s, path, 600, 538)


def main() raises:
    seed(1)
    var walks: List[List[List[Int]]] = [walk(EXAMPLE), walk(EXAMPLE)]
    draw_walk_pair(walks, "figures/total/walk-pair.svg")
    draw_clocks("figures/total/walk-clocks.svg")
    draw_distance("figures/total/walk-distance.svg")
