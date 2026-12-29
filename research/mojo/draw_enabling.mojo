"""The smallest causal graphs of a walk: every walk of every history is cut as
short as it can be with this walk still possible, and what is left is drawn,
each row in colex order (its minimal enablings). Where one edge or another
will do, there is a figure for each.

The walk is random up to G_n (every open move equally likely).

    mojo run -I mojo mojo/draw_enabling.mojo [n seed ...]

By default the walk of docs/rule/causal.md (233, to G4), and into build/ walks 1,
27 and 36 to G4 and walk 327 to G5.
"""

from std.random import seed
from std.sys import argv

from figures.birth_layout import Figure, colour, HALF, TICK, TOP
from figures.pinned import Pinned
from figures.render import save
from figures.scene import Scene, INK, ORANGE
from unfolding.causal import Causal
from unfolding.lazy import walk_within


def draw(levels: Int, number: Int, note: String = "") raises:
    var q = Causal()
    seed(number)
    var walk = walk_within(levels)
    var taken = q.follow(walk)
    var makings = q.makings()
    var sets = q.enabling(taken, makings)

    var name = String("" if levels == 4 else String("g", levels, "-"), number)
    for k in range(len(sets)):
        var which = String()
        var file = name
        if len(sets) > 1:
            which = String("Smallest causal graph ", k + 1, " of ", len(sets))
            file += "-" + String(k + 1)
        var path = String("build/figures/causal/enabling-", file, ".svg")
        graph(q, levels, taken, q.grounded(sets[k]), which, note if note else path)


def graph(
    q: Causal, levels: Int, taken: List[Int],
    set: List[Int], which: String, path: String,
) raises:
    var keep = List[Bool](length=len(q.events), fill=False)
    for i in set:
        keep[i] = i > 0

    var f = Figure(False)
    f.build(q, levels, keep)
    f.mark_stuck(q, taken)
    var last = 0
    var boxes = 0
    var y = List[Float64]()
    for i in range(len(f.items)):
        last = max(last, f.items[i].time)
        boxes += Int(f.items[i].event >= 0)
        y.append(f.y(i))
    # every row in colex order; how far left or right, for readable arrows
    var edges = f.ends.copy()
    for i in f.birth:
        edges.append(i)
    var weight = List[Float64](length=len(edges) // 2, fill=1.0)
    var layout = Pinned(y, edges, weight, List[Int](), f.colex(q))
    layout.arrange(300000)

    var low = 0.0
    var high = 0.0
    for x in layout.x:
        low = min(low, x)
        high = max(high, x)
    # room for the notes, with the drawing in the middle
    var width = max(high - low + 200, 820.0)
    for i in range(len(f.items)):
        f.items[i].x = layout.x[i] - (low + high) / 2 + width / 2 + 20

    var s = Scene()
    var title = String("The causal graph of a random walk of ", len(taken), " moves, to G", levels)
    s.text(20, 24, title, 17, INK, "start", True)
    s.text(20, 44, String("the ", boxes, " edges and jumps it cannot be made without"), 14, INK, "start")
    s.text(20, 62, "Causes and effects flow from top to bottom. " + which, 14, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + TICK * Float64(t)
        s.line(60, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("step ", t), 12, INK, "start")
    f.paint(s, q, False, False)  # one history: no roots or lassos to mark
    for i in range(len(f.items)):
        ref item = f.items[i]
        if item.event < 0:
            continue
        var steps = String()
        for n in range(len(taken)):
            if taken[n] == item.event:
                steps += String("," if steps.byte_length() else "", n + 1)
        if steps.byte_length():
            s.text(item.x + HALF + 4, f.y(i) + 5, steps, 15, ORANGE, "start", True)

    var foot = TOP + TICK * Float64(last) + 50
    for k in range(1, levels + 1):
        var x = 20.0 + 90 * Float64(k - 1)
        s.line(x, foot, x + 28, foot, colour(k), 2.4)
        s.text(x + 36, foot + 4, String("G", k), 13, colour(k), "start")
    var notes: List[String] = [
        "Box [x][y]: an edge, or a jump (dashed). Orange number: the step of the walk along it. Cause is above effect.",
        "Grey arrows: its birth direction, x to y, whichever way the walk goes. Dashed circle: there the walk could only jump.",
        "Colour arrow: the edge crossed, last, by the walk that made the box's edge (the birth tree).",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 26 + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(width), Int(foot + 86))
    print(path, ":", boxes, "boxes")


def main() raises:
    var args = argv()
    if len(args) < 3:
        draw(4, 233, "figures/causal/walk-causal.svg")
        for number in [1, 27, 36]:
            draw(4, number)
        draw(5, 327)
    for i in range(2, len(args)):
        draw(atol(args[1]), atol(args[i]))
