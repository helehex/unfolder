"""The smallest causal graphs of a walk: every walk of every history is cut as
short as it can be with this walk still possible, and what is left is drawn,
laid out like the birth trees (its minimal enablings). Where one edge or another
will do, there is a figure for each.

The walk is random up to G_n (every open move equally likely).

    mojo run -I mojo mojo/draw_enabling.mojo [n seed ...]

By default walks 1, 27, 36 and 233 to G4, and to G5 walk 327, which needs an
edge off every birth line, and walk 18758, which has two smallest causal graphs.
Each is the smallest such among the first 400 and 20000 seeds.
"""

from std.random import seed
from std.sys import argv

from figures.birth_layout import Figure, arrow, colour, HALF, SLOT, TICK, TOP
from figures.render import save
from figures.scene import Scene, INK, ORANGE
from unfolding.causal import Causal
from unfolding.lazy import walk_within
from unfolding.order import Order


def draw(levels: Int, number: Int) raises:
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
        graph(q, levels, walk, taken, sets[k], Order(q, sets[k], makings), which, String("figures/causal/enabling-", file, ".svg"))


def graph(
    q: Causal, levels: Int, walk: List[List[Int]], taken: List[Int],
    set: List[Int], order: Order, which: String, path: String,
) raises:
    var keep = List[Bool](length=len(q.events), fill=False)
    for i in set:
        keep[i] = i > 0

    var f = Figure(False)
    f.build(q, levels, keep, taken)
    var slot = 0
    f.place(0, slot)
    var last = 0
    var boxes = 0
    for item in f.items:
        last = max(last, item.time)
        boxes += Int(item.event >= 0)

    # room for the notes, with the trees in the middle
    var width = max(90.0 + SLOT * Float64(slot) + 40, 820.0)
    var shift = (width - SLOT * Float64(slot) - 130) / 2
    for i in range(len(f.items)):
        f.items[i].x += shift

    var s = Scene()
    var title = String("The walk")
    for label in walk:
        var text = String(" [")
        for k in range(len(label)):
            text += String("," if k else "", label[k])
        title += text + "]"
    s.text(20, 24, title, 17, INK, "start", True)
    s.text(20, 44, String("needs these edges and jumps: ", boxes), 14, INK, "start")
    s.text(20, 62, "Causes and effects flow from top to bottom. " + which, 14, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + TICK * Float64(t)
        s.line(60, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("t = ", t), 12, INK, "start")
    f.paint(s, q, False, False)  # one history: no roots or lassos to mark
    # a direct cause in a graph below, other than the edge walked
    var at = Dict[Int, Int]()
    for i in range(len(f.items)):
        if f.items[i].event >= 0:
            at[f.items[i].event] = i
    var causes = order.direct(taken)
    var dotted = 0
    for p in range(len(order.events)):
        var i = order.events[p]
        ref e = q.events[i]
        if e.jump:
            continue
        for c in causes[p]:
            var x = order.events[c]
            if q.events[x].level < e.level and x != e.walked:
                arrow(s, f, at[x], at[i], colour(e.level), 1.3, "1.5 3")
                dotted += 1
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
        "Box [x][y]: an edge, or a jump (dashed). Orange number: the step of the walk along it.",
        "Grey arrows: its birth direction, x to y, whichever way the walk goes. Dashed circle: there the walk could only jump.",
        "Colour arrow: the edge crossed, last, by the walk that made the box's edge (the birth tree).",
    ]
    if dotted:
        notes.append("Dotted arrow: a direct cause in a graph below, besides the edge walked.")
    for i in range(len(notes)):
        s.text(20, foot + 26 + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(width), Int(foot + 26) + 20 * len(notes))
    print(path, ":", boxes, "boxes,", dotted, "dotted arrows")


def main() raises:
    var args = argv()
    if len(args) < 3:
        for number in [1, 27, 36, 233]:
            draw(4, number)
        for number in [327, 18758]:
            draw(5, number)
    for i in range(2, len(args)):
        draw(atol(args[1]), atol(args[i]))
