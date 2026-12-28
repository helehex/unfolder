"""THROWAWAY: remove once the total unfolding is settled. Its walks are built
from nothing, on no other file but the drawing tools.

    mojo run -I mojo mojo/test_walks_scratch.mojo [n, default 4]

The reading under test. A walk is on a graph G at a vertex x. It jumps: a tick
passes and it stands at the root of H = U(G, x). Each step then goes one row
down H, along a path of G from x (stays included). At the first repeat, the
lasso constraint, it dies on G, at a node y of H; it goes on from there by
jumping: G := H, x := y. It may also jump early, from any node it stands on. It
starts on G1, the single vertex [0]. Every walk to G_n is followed, each move
checked to go one tick down, and all of them drawn, one node a label.
"""

from std.sys import argv

from figures.render import save
from figures.scene import Scene, INK, BLUE, GREEN, ORANGE

comptime R = 24.0
comptime SLOT = 66.0
comptime GAP = 100.0
comptime TICK = 100.0
comptime TOP = 90.0


@fieldwise_init
struct Graph(Copyable, Movable):
    var label: List[List[Int]]
    var adj: List[List[Int]]


def text(label: List[Int]) -> String:
    var out = String("[")
    for k in range(len(label)):
        out += String("," if k else "", label[k])
    return out + "]"


struct Walks(Movable):
    """The moves of every walk followed, one node a label."""

    var label: List[List[Int]]
    var alive: List[Bool]
    """Some walk arrives at the node without repeating."""
    var index: Dict[String, Int]
    var tail: List[Int]
    var head: List[Int]
    var jumps: List[Bool]
    var seen: Dict[String, Bool]
    var ends: Int
    """Walks that die in the last graph."""

    def __init__(out self):
        self.label = List[List[Int]]()
        self.alive = List[Bool]()
        self.index = Dict[String, Int]()
        self.tail = List[Int]()
        self.head = List[Int]()
        self.jumps = List[Bool]()
        self.seen = Dict[String, Bool]()
        self.ends = 0

    def at(mut self, label: List[Int]) raises -> Int:
        var name = text(label)
        if name not in self.index:
            self.index[name] = len(self.label)
            self.label.append(label.copy())
            self.alive.append(False)
        return self.index[name]

    def move(mut self, a: List[Int], b: List[Int], jumped: Bool, repeat: Bool) raises:
        if b[len(b) - 1] != a[len(a) - 1] + 1:
            raise Error("a walk goes " + text(a) + " to " + text(b) + ", not one tick down")
        var i = self.at(a)
        var j = self.at(b)
        if not repeat:
            self.alive[j] = True
        var key = String(i, " ", j)
        if key not in self.seen:
            self.seen[key] = True
            self.tail.append(i)
            self.head.append(j)
            self.jumps.append(jumped)


def node(
    mut h: Graph, mut index: Dict[Int, Int], g: Graph, v: Int, d: Int, t: Int,
) raises -> Int:
    """The node (v, d) of U(G, x), made if it is not there."""
    var key = d * len(g.adj) + v
    if key not in index:
        index[key] = len(h.label)
        var label = g.label[v].copy()
        label.append(t + d)
        h.label.append(label^)
        h.adj.append(List[Int]())
    return index[key]


def explore(
    mut h: Graph, mut index: Dict[Int, Int], g: Graph, mut path: List[Int], t: Int,
) raises:
    """Adds to U(G, x) every path and lasso that goes on from `path`."""
    var end = path[len(path) - 1]
    var d = len(path) - 1
    var a = node(h, index, g, end, d, t)
    var next = g.adj[end].copy()
    next.append(end)
    for v in next:
        var b = node(h, index, g, v, d + 1, t)
        if b not in h.adj[a]:
            h.adj[a].append(b)
            h.adj[b].append(a)
        if v not in path:
            path.append(v)
            explore(h, index, g, path, t)
            _ = path.pop()


def jump(
    g: Graph, x: Int, t: Int, level: Int, last: Int, mut walks: Walks,
) raises:
    """Every walk that jumps from vertex x of g = G_level at time t."""
    var h = Graph(List[List[Int]](), List[List[Int]]())
    var index = Dict[Int, Int]()
    var path: List[Int] = [x]
    explore(h, index, g, path, t + 1)
    var root = index[x]
    walks.move(g.label[x], h.label[root], True, False)
    step(g, h, index, path, level + 1, last, walks)


def step(
    g: Graph, h: Graph, index: Dict[Int, Int], mut path: List[Int], level: Int,
    last: Int, mut walks: Walks,
) raises:
    """Every way on: the walk follows `path` of g, recorded in h = G_level."""
    var end = path[len(path) - 1]
    var here = index[(len(path) - 1) * len(g.adj) + end]
    var t = h.label[here][len(h.label[here]) - 1]
    if level < last:
        jump(h, here, t, level, last, walks)  # early
    var next = g.adj[end].copy()
    next.append(end)
    for v in next:
        var y = index[len(path) * len(g.adj) + v]
        var repeat = v in path
        walks.move(h.label[here], h.label[y], False, repeat)
        if not repeat:
            path.append(v)
            step(g, h, index, path, level, last, walks)
            _ = path.pop()
        elif level == last:
            walks.ends += 1
        else:
            jump(h, y, t + 1, level, last, walks)


def draw(w: Walks, last: Int, path: String) raises:
    var n = len(w.label)
    var x = List[Float64](length=n, fill=0.0)
    var at = 90.0
    var heads = List[Float64]()
    # proper coordinates: a node's column is its previous vertex, the columns in
    # that graph's reading order (by time, then column)
    var order = List[Int]()
    for level in range(1, last + 1):
        var members = List[Int]()
        for i in range(n):
            if len(w.label[i]) != level:
                continue
            var column = 0
            if level > 1:
                var before = w.label[i].copy()
                _ = before.pop()
                var name = text(before)
                while text(w.label[order[column]]) != name:
                    column += 1
            x[i] = at + SLOT * Float64(column)
            var k = len(members)
            while k:
                var s = w.label[members[k - 1]][level - 1]
                if s < w.label[i][level - 1] or s == w.label[i][level - 1] and x[members[k - 1]] < x[i]:
                    break
                k -= 1
            members.insert(k, i)
        var wide = SLOT * Float64(max(1, len(order)) - 1)
        heads.append(at + wide / 2)
        at += wide + GAP
        order = members^

    def y(i: Int) {imm w} -> Float64:
        return TOP + TICK * Float64(w.label[i][len(w.label[i]) - 1])

    var deepest = 0
    for label in w.label:
        deepest = max(deepest, label[len(label) - 1])
    var colours: List[String] = [INK, BLUE, GREEN, ORANGE]
    var width = max(at, 700.0)
    var foot = TOP + TICK * Float64(deepest) + 60
    var s = Scene()
    s.text(20, 28, String("Every walk to G", last, ", one node a label"), 17, INK, "start", True)
    for level in range(last):
        s.text(heads[level], 56, String("G", level + 1), 15, colours[level % 4], "middle", True)
    for time in range(deepest + 1):
        var row = TOP + TICK * Float64(time)
        s.line(60, row, width - 20, row, INK, 0.6, "1 5", 0.3)
        s.text(20, row + 4, String("t = ", time), 12, INK, "start")
    for e in range(len(w.tail)):
        var a = w.tail[e]
        var b = w.head[e]
        # birth direction: from the smaller label at the first entry that differs
        var born = len(w.label[a]) < len(w.label[b])
        for k in range(min(len(w.label[a]), len(w.label[b]))):
            if w.label[a][k] != w.label[b][k]:
                born = w.label[a][k] < w.label[b][k]
                break
        if not born:
            a, b = b, a
        var color = colours[(len(w.label[w.head[e]]) - 1) % 4]
        s.edge(x[a], y(a), x[b], y(b), R, color, 1.2, 7.0, "6 4" if w.jumps[e] else "")
    for i in range(n):
        s.circle(x[i], y(i), R, colours[(len(w.label[i]) - 1) % 4], 1.8, "", len(w.label[i]) > 1 and not w.alive[i])
        s.label(x[i], y(i), text(w.label[i]), R)
    var notes: List[String] = [
        "Every move of every walk goes one tick down. Arrows point in birth direction, so some point up.",
        "Solid: a step. Dashed arrow: a jump, early or after a repeat. Dashed circle: a walk arriving there has repeated.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(width), Int(foot + 40))


def main() raises:
    var args = argv()
    var last = atol(args[1]) if len(args) > 1 else 4
    var seed = Graph([[0]], [List[Int]()])
    var walks = Walks()
    jump(seed, 0, 0, 1, last, walks)
    var count = List[Int](length=last, fill=0)
    for label in walks.label:
        count[len(label) - 1] += 1
    var sizes = String()
    for c in count:
        sizes += String(" ", c)
    print("nodes by graph:" + sizes + ", moves:", len(walks.tail), ", walks:", walks.ends)
    if last <= 4:  # a picture of G5 would be unreadable
        draw(walks, last, "figures/total/scratch-walks.svg")
