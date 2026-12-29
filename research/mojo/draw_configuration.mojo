"""The events made after a number of picks, each even among the open ones
(docs/rule/causal.md, "One event at a time"). Takes seeds, and draws each into
build/.

    mojo run -I mojo mojo/draw_configuration.mojo [seed ...]

An event hangs under the one before it on a walk to it, so the lines are a tree.
Down is time and across has no meaning. A coloured arrow comes from the edge a
step walks.
"""

from std.random import seed
from std.sys import argv

from figures.render import save
from figures.scene import Scene, INK, ORANGE, BLUE, GREEN, PURPLE, RED
from unfolding.lattice import is_step
from unfolding.open import Configuration

comptime PICKS = 100
comptime COLUMN = 17.0
comptime RADIUS = 4.0
comptime TOP = 84.0
comptime LEFT = 60.0
comptime LATTICE_COLUMN = 26.0
comptime LATTICE_ROW = 72.0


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


def before(a: List[Int], b: List[Int]) -> Bool:
    """Whether a comes first, comparing entry by entry; a prefix comes first."""
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            return a[i] < b[i]
    return len(a) < len(b)


def colex(a: List[Int], b: List[Int]) -> Bool:
    """Whether a comes first, comparing from the last entry back; the shorter
    comes first where one ends the other."""
    for i in range(min(len(a), len(b))):
        var x = a[len(a) - 1 - i]
        var y = b[len(b) - 1 - i]
        if x != y:
            return x < y
    return len(a) < len(b)


def text_of(a: List[Int]) -> String:
    var out = String("[")
    for i in range(len(a)):
        out += ("," if i else "") + String(a[i])
    return out + "]"


def find(points: List[List[Int]], p: List[Int]) -> Int:
    for i in range(len(points)):
        if points[i] == p:
            return i
    return -1


def on_lattice(c: Configuration, number: Int) raises:
    """The same events on the lattice with no stopping rule, clock not reset: a
    node is a list of times, so events of different histories can share one.
    Down is the last time, across the list without it."""
    var points: List[List[Int]] = [List[Int]()]
    var tails = List[Int]()
    var heads = List[Int]()
    var levels = List[Int]()
    var jumps = List[Bool]()
    var shared = 0
    for e in c.events:
        var from_ = c.graphs[e.graph].parent if e.jump else e.graph
        var a = c.times(from_, e.tail)
        var b = c.times(e.graph, e.head)
        # each event is a step of the lattice
        if e.jump:
            if len(b) != len(a) + 1 or b[len(b) - 1] != (a[len(a) - 1] + 1 if a else 1):
                raise Error("a jump off the lattice")
        elif not is_step(a, b):
            raise Error("a step off the lattice")
        for p in [a.copy(), b.copy()]:
            if find(points, p) < 0:
                points.append(p.copy())
        var x = find(points, a)
        var y = find(points, b)
        if not e.jump and before(b, a):
            x, y = y, x
        var again = False
        for k in range(len(tails)):
            again = again or (tails[k] == x and heads[k] == y)
        if again:
            shared += 1
            continue
        tails.append(x)
        heads.append(y)
        levels.append(c.graphs[e.graph].level)
        jumps.append(e.jump)

    # a column for each list without its last time, in order
    var columns: List[List[Int]] = [List[Int]()]
    for p in points:
        if not p:
            continue
        var under = p.copy()
        _ = under.pop()
        if find(columns, under) < 0:
            var at = 0
            while at < len(columns) and colex(columns[at], under):
                at += 1
            columns.insert(at, under^)

    var x = List[Float64]()
    var time = List[Int]()
    var last = 0
    for p in points:
        var under = p.copy()
        var t = under.pop() if under else 0
        x.append(LEFT + LATTICE_COLUMN * Float64(find(columns, under)))
        time.append(t)
        last = max(last, t)
    var width = max(680.0, LEFT + LATTICE_COLUMN * Float64(len(columns)) + 40)
    var top = 140.0

    def down(i: Int) {imm time, imm top} -> Float64:
        return top + LATTICE_ROW * Float64(time[i])

    var s = Scene()
    s.text(16, 24, String("The same ", PICKS, " events on the lattice with no stopping rule (seed ", number, ")"), 15, INK, "start", True)
    s.text(16, 44, String(
        "Node: a list of times. Down: its last time. Column: the list without it, in colex order. ",
        len(points), " nodes, ", len(tails), " edges and jumps."), 11, INK, "start")
    s.text(16, 60, String(
        "Arrows: birth direction. Dashed: a jump. Dotted: lattice steps between these nodes, not picked. ",
        shared, " events fall on an edge already drawn."), 11, INK, "start")
    for k in range(len(columns)):
        s.text(LEFT + LATTICE_COLUMN * Float64(k), 80.0 + 11.0 * Float64(k % 4), text_of(columns[k]), 8, INK)
    for t in range(last + 1):
        var at = top + LATTICE_ROW * Float64(t)
        s.line(36, at, width - 12, at, INK, 0.6, "1 5", 0.3)
        s.text(10, at + 4, String("t=", t), 11, INK, "start")
    # the lattice between the nodes drawn
    for i in range(len(points)):
        for j in range(len(points)):
            if len(points[i]) == len(points[j]) and time[j] == time[i] + 1 and is_step(points[i], points[j]):
                var made = False
                for k in range(len(tails)):
                    made = made or (tails[k] == i and heads[k] == j) or (tails[k] == j and heads[k] == i)
                if not made:
                    s.edge(x[i], down(i), x[j], down(j), RADIUS, INK, 0.8, 0.0, "1.5 3", 0.6)
    for k in range(len(tails)):
        var i = tails[k]
        var j = heads[k]
        s.edge(x[i], down(i), x[j], down(j), RADIUS, colour(levels[k]), 1.3, 5.0, "4 3" if jumps[k] else "")
    for i in range(len(points)):
        # the graph whose node it is: one past its number of times
        mark(s, x[i], down(i), len(points[i]) + 1)
    var foot = top + LATTICE_ROW * Float64(last) + 34
    var deepest = 1
    for p in points:
        deepest = max(deepest, len(p) + 1)
    s.text(16, foot, "node of", 11, INK, "start")
    for level in range(1, deepest + 1):
        var at = 84.0 + 52.0 * Float64(level - 1)
        mark(s, at, foot - 4, level)
        s.text(at + 8, foot, String("G", level), 11, colour(level), "start")
    save(s, String("build/configuration-", number, "-lattice.svg"), Int(width), Int(foot + 20))
    print("seed", number, "on the lattice: nodes", len(points), "edges", len(tails), "events sharing an edge", shared, "columns", len(columns))


def draw(number: Int) raises:
    seed(number)
    var c = Configuration()
    c.pick_evenly(PICKS)
    on_lattice(c, number)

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
