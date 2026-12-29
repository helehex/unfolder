"""The events made after a number of picks, each even among the open ones
(docs/rule/causal.md, "One event at a time"). Takes seeds, and draws each into
build/.

    mojo run -I mojo mojo/draw_configuration.mojo [seed ...]

An event hangs under the one before it on a walk to it, so the lines are a tree.
Down is time and across has no meaning. A coloured arrow comes from the edge a
step walks.
"""

from std.random import seed, random_ui64
from std.sys import argv

from figures.render import save
from figures.scene import Scene, INK, ORANGE, BLUE, GREEN, PURPLE, RED
from unfolding.open import Configuration

comptime PICKS = 100
comptime COLUMN = 17.0
comptime RADIUS = 4.0
comptime TOP = 84.0
comptime LEFT = 60.0


def colour(level: Int) -> String:
    """The colour of an event of G_level; they repeat past the sixth."""
    var all: List[String] = [INK, ORANGE, BLUE, GREEN, PURPLE, RED]
    return all[(level - 1) % len(all)]


def mark(mut s: Scene, x: Float64, y: Float64, level: Int):
    """A circle for an event of G1 to G6, a square past that."""
    if level <= 6:
        s.circle(x, y, RADIUS, colour(level), 1.8)
        return
    var l = x - RADIUS
    var r = x + RADIUS
    var t = y - RADIUS
    var b = y + RADIUS
    s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), colour(level), 1.8)


def place(children: List[List[Int]], i: Int, mut x: List[Float64], mut leaves: Int):
    """A leaf takes the next column, any other the middle of its children."""
    if not children[i]:
        x[i] = Float64(leaves)
        leaves += 1
        return
    for child in children[i]:
        place(children, child, x, leaves)
    x[i] = (x[children[i][0]] + x[children[i][len(children[i]) - 1]]) / 2


def draw(number: Int) raises:
    seed(number)
    var c = Configuration()
    for _ in range(PICKS):
        var open = c.open()
        _ = c.make(open[Int(random_ui64(0, UInt64(len(open) - 1)))])

    # one tree under [] itself, which is the last entry
    var n = len(c.events)
    var children = List[List[Int]](length=n + 1, fill=List[Int]())
    var walked = 0
    var last = 0
    var deepest = 1
    for i in range(n):
        ref e = c.events[i]
        children[n if e.tip < 0 else e.tip].append(i)
        walked += Int(e.walked >= 0)
        last = max(last, e.time)
        deepest = max(deepest, c.graphs[e.graph].level)
    var x = List[Float64](length=n + 1, fill=0.0)
    var leaves = 0
    place(children, n, x, leaves)

    var width = max(640.0, LEFT + COLUMN * Float64(leaves) + 30)
    var shift = (width - LEFT - COLUMN * Float64(leaves)) / 2
    var row = max(46.0, width / 2.2 / Float64(last))

    def across(i: Int) {imm x, imm shift} -> Float64:
        return LEFT + shift + COLUMN * (x[i] + 0.5)

    def down(i: Int) {imm c, imm row, imm n} -> Float64:
        return TOP + row * Float64(0 if i == n else c.events[i].time)

    var s = Scene()
    s.text(16, 24, String(PICKS, " events picked, each even among the open ones (seed ", number, ")"), 15, INK, "start", True)
    s.text(16, 44, String(
        "Down: time. Line: the event before it on a walk (dashed: a jump). Arrow: the edge walked (",
        walked, " steps)."), 11, INK, "start")
    for t in range(last + 1):
        var at = TOP + row * Float64(t)
        s.line(36, at, width - 12, at, INK, 0.6, "1 5", 0.3)
        s.text(10, at + 4, String("t=", t), 11, INK, "start")
    for i in range(n):
        ref e = c.events[i]
        if e.walked >= 0:
            s.edge(across(e.walked), down(e.walked), across(i), down(i), RADIUS + 1, colour(c.graphs[e.graph].level), 0.7, 5.0, "", 0.45)
    for i in range(n):
        ref e = c.events[i]
        var from_ = n if e.tip < 0 else e.tip
        s.line(across(from_), down(from_), across(i), down(i), INK, 0.9, "4 3" if e.jump else "")
    s.circle(across(n), down(n), RADIUS, INK, 1.2)
    for i in range(n):
        mark(s, across(i), down(i), c.graphs[c.events[i].graph].level)

    var foot = TOP + row * Float64(last) + 34
    s.text(16, foot, "event in", 11, INK, "start")
    for level in range(1, deepest + 1):
        var at = 84.0 + 52.0 * Float64(level - 1)
        mark(s, at, foot - 4, level)
        # an event of the graph U(G_k, r) is in G_(k+1)
        s.text(at + 8, foot, String("G", level), 11, colour(level), "start")
    save(s, String("build/configuration-", number, ".svg"), Int(width), Int(foot + 20))

    var sizes = List[Int](length=deepest + 1, fill=0)
    var jumps = 0
    for e in c.events:
        sizes[c.graphs[e.graph].level] += 1
        jumps += Int(e.jump)
    var per = String()
    for level in range(2, deepest + 1):
        per += String(" G", level, ":", sizes[level])
    print("seed", number, "| events", n, "| jumps", jumps, "| walked edges", walked, "| graphs started", len(c.graphs) - 1,
          "| latest time", last, "| still open", len(c.open()), "|" + per)


def main() raises:
    var args = argv()
    if len(args) == 1:
        draw(1)
        draw(2)
    for i in range(1, len(args)):
        draw(atol(args[i]))
