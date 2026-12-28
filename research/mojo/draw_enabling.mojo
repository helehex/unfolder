"""The minimal enabling of a walk, laid out like the birth trees: the fewest
events, from every history, with which the walk could still have been made. A
random walk up to G4 (every open move equally likely), one figure for each seed.
To G4 there is one, the walk's past cone (Causal.past).

    mojo run -I mojo mojo/draw_enabling.mojo [seed ..., default 1 27]
"""

from std.random import seed
from std.sys import argv

from figures.birth_layout import Figure, colour, HALF, SLOT, TICK, TOP
from figures.render import save
from figures.scene import Scene, INK, ORANGE
from unfolding.causal import Causal
from unfolding.lazy import walk_within

comptime LEVELS = 4


def draw(number: Int) raises:
    var q = Causal()
    seed(number)
    var walk = walk_within(LEVELS)
    var taken = q.follow(walk)
    var past = q.past(taken)

    # the edges on a birth line of a step: the step's own, what it crossed, ...
    var born = List[Bool](length=len(q.events), fill=False)
    for t in taken:
        var e = t
        while e >= 0:
            born[e] = True
            e = q.events[e].walked
    var keep = List[Bool](length=len(q.events), fill=False)
    var extra = List[Bool](length=len(q.events), fill=False)
    for i in range(1, len(q.events)):
        keep[i] = past[i] > 0
        extra[i] = keep[i] and not born[i]

    var f = Figure(False)
    f.build(q, LEVELS, keep)
    var slot = 0
    f.place(0, slot)
    var last = 0
    var boxes = 0
    var extras = 0
    for item in f.items:
        last = max(last, item.time)
        boxes += Int(item.event >= 0)
    for x in extra:
        extras += Int(x)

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
    s.text(20, 28, title, 17, INK, "start", True)
    s.text(20, 50, String("needs these edges and jumps: ", boxes, ". On no birth line of its steps: ", extras), 14, INK, "start")
    for t in range(last + 1):
        var at = TOP + TICK * Float64(t)
        s.line(60, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("t = ", t), 12, INK, "start")
    f.paint(s, q, extra, False)  # one history, so no roots to tell apart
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
    for k in range(1, LEVELS + 1):
        var x = 20.0 + 90 * Float64(k - 1)
        s.line(x, foot, x + 28, foot, colour(k), 2.4)
        s.text(x + 36, foot + 4, String("G", k), 13, colour(k), "start")
    var notes: List[String] = [
        "Orange number: the step of the walk along this edge." + (" Thick box: on no birth line of a step." if extras else ""),
        "Colour arrow (birth tree): from what a step crossed to the edge it made. A birth line follows these up.",
        "Grey arrows: from x to the box to y. To cross or leave y, some box must lead into it. Dashed box: a jump.",
        "No other edge of any history is needed, and a walk back along an edge needs no first trip along it. Down is time.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 26 + 20 * Float64(i), notes[i], 13, INK, "start")
    var path = String("figures/causal/enabling-", number, ".svg")
    save(s, path, Int(width), Int(foot + 106))
    print(path, ":", boxes, "boxes,", extras, "on no birth line")


def main() raises:
    var args = argv()
    if len(args) < 2:
        draw(1)
        draw(27)
    for i in range(1, len(args)):
        draw(atol(args[i]))
