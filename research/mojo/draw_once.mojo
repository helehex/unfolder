"""Figures of docs/other-rules/repeat-rules.md, section 8: the graphs grown under
the once-per-pattern walk rules (unfolding/once.mojo).

Columns are the vertices of the graph before, in colex order, and rows are times.
Arrows are birth arrows, dead nodes are dashed, the thick ring is the root.

Run from research/:

    mojo run -I mojo mojo/draw_once.mojo
"""

from figures.scene import Scene, INK
from figures.render import save
from unfolding.once import (
    Graph, Memory, State, followers, start, whole, last,
    STANDARD, SHAPES, LENGTHS, LENGTH_PIECES, SHAPE_PIECES,
)


def f(x: Int) -> Float64:
    return Float64(x)


def colex_less(a: List[Int], b: List[Int]) -> Bool:
    for i in range(min(len(a), len(b))):
        var x = a[len(a) - 1 - i]
        var y = b[len(b) - 1 - i]
        if x != y:
            return x < y
    return len(a) < len(b)


def born_before(a: List[Int], b: List[Int]) -> Bool:
    """Whether the first entry in which a and b differ is smaller in a."""
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            return a[i] < b[i]
    return len(a) < len(b)


struct Placed(Movable):
    var column: List[Int]
    var row: List[Int]
    var columns: Int
    var rows: Int

    def __init__(out self, g: Graph):
        var words = List[List[Int]]()
        var first = 1 << 30
        for name in g.names:
            first = min(first, last(name))
            var word = List[Int](name[0 : len(name) - 1]) if len(name) else List[Int]()
            var found = False
            for other in words:
                if not colex_less(word, other) and not colex_less(other, word):
                    found = True
                    break
            if not found:
                var at = len(words)
                while at > 0 and colex_less(word, words[at - 1]):
                    at -= 1
                words.insert(at, word^)
        self.column = List[Int]()
        self.row = List[Int]()
        self.rows = 1
        self.columns = max(1, len(words))
        for name in g.names:
            var word = List[Int](name[0 : len(name) - 1]) if len(name) else List[Int]()
            for c in range(len(words)):
                if not colex_less(word, words[c]) and not colex_less(words[c], word):
                    self.column.append(c)
                    break
            self.row.append(last(name) - first)
            self.rows = max(self.rows, last(name) - first + 1)


def draw(
    mut s: Scene, g: Graph, x: Float64, y: Float64, dx: Float64, dy: Float64,
    title: String, named: Bool,
):
    """Draws g with its first column at x and its root row at y."""
    var p = Placed(g)
    var r = 10.0 if named else 3.0
    var mid = x + dx * f(p.columns - 1) / 2
    s.text(mid, y - 22, title, 12)
    for a in range(len(g.adj)):
        var ax = x + dx * f(p.column[a])
        var ay = y + dy * f(p.row[a])
        for b in g.adj[a]:
            if born_before(g.names[a], g.names[b]):
                s.edge(
                    ax, ay, x + dx * f(p.column[b]), y + dy * f(p.row[b]), r, INK,
                    1.0 if named else 0.6, 6.0 if named else 3.5,
                )
    for a in range(len(g.adj)):
        var ax = x + dx * f(p.column[a])
        var ay = y + dy * f(p.row[a])
        s.circle(ax, ay, r, INK, 2.6 if p.row[a] == 0 else 1.0, "", not g.alive[a])
        if named:
            # Max's notation: the root's time 0 in front
            var text = String("0")
            for e in g.names[a]:
                text += String(e)
            s.label(ax, ay, text, r)


def eager(rule: Int, levels: Int) raises -> List[Graph]:
    """G2, G3, ... along the first walk that repeats on every graph."""
    var memory = Memory(rule)
    var state = start()
    var out = List[Graph]()
    for _ in range(levels):
        var made = followers(memory, state)
        if not made:
            break
        state = made[0].copy()
        out.append(state.g.copy())
    return out^


def repeating() raises:
    var s = Scene()
    s.text(20, 24, "The walk that repeats on every graph", 16, INK, "start", True)

    s.text(20, 52, "shapes, whole walk: it goes on", 13, INK, "start", True)
    var shapes = eager(SHAPES, 4)
    var x = 40.0
    var low = 0.0
    for k in range(len(shapes)):
        var p = Placed(shapes[k])
        var named = len(shapes[k].adj) <= 8
        var dx = 44.0 if named else 26.0
        var dy = 40.0 if named else 30.0
        draw(
            s, shapes[k], x, 98, dx, dy,
            String("G", k + 2, ": ", len(shapes[k].adj), " nodes"), named,
        )
        x += dx * f(p.columns - 1) + 90
        low = max(low, dy * f(p.rows - 1))

    var base = 98.0 + low + 50
    s.text(20, base, "lengths (whole or pieces), and shapes by pieces: no third repeat", 13, INK, "start", True)
    var lengths = eager(LENGTH_PIECES, 4)
    x = 40.0
    for k in range(len(lengths)):
        var p = Placed(lengths[k])
        draw(
            s, lengths[k], x, base + 46, 44, 40,
            String("G", k + 2, ": ", len(lengths[k].adj), " nodes"), True,
        )
        x += 44.0 * f(p.columns - 1) + 90
    s.text(x - 30, base + 90, "the same path of 3 for ever", 12, INK, "start")
    save(s, "figures/once/repeating.svg", 700, Int(base) + 150)


def unspent() raises:
    """G3 and G4 of the history that jumps before moving, so nothing is spent."""
    var s = Scene()
    s.text(20, 24, "Before any repeat is spent", 16, INK, "start", True)
    var rules: List[Int] = [STANDARD, LENGTH_PIECES, SHAPE_PIECES]
    var titles: List[String] = ["whole walk (the standard rule)", "lengths, pieces", "shapes, pieces"]
    var y = 56.0
    for i in range(3):
        var memory = Memory(rules[i])
        var two = whole(start().g, 0, List[Int](), memory)
        var three = whole(two[0], 0, List[Int](), memory)
        var four = whole(three[0], 0, List[Int](), memory)
        var a = Placed(three[0])
        var b = Placed(four[0])
        s.text(20, y, titles[i], 13, INK, "start", True)
        var dy = 16.0
        draw(
            s, three[0], 50, y + 46, 34, 30,
            String("G3: ", len(three[0].adj), " nodes, ", three[0].edges(), " edges"), False,
        )
        draw(
            s, four[0], 250, y + 46, 62, dy,
            String("G4: ", len(four[0].adj), " nodes, ", four[0].edges(), " edges"), False,
        )
        y += max(30.0 * f(a.rows - 1), dy * f(b.rows - 1)) + 92
    save(s, "figures/once/unspent.svg", 700, Int(y))


def main() raises:
    repeating()
    unspent()
