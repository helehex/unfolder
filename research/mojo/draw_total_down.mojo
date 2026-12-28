"""The total unfolding with walks that only go down. A walk is a walk of the
rule U on the graph below, each step one row down, and it takes the repeating
step: there it dies, and jumps by unfolding the graph it stands in about that
node. It starts from the single vertex [0].

    mojo run -I mojo mojo/draw_total_down.mojo [n, default 3]

Draws every node and step of the walks up to G_n, one node a label, and prints
those walks.
"""

from std.sys import argv

from figures.render import save
from figures.scene import Scene, INK, BLUE, GREEN, ORANGE, PURPLE
from unfolding.causal import Causal

comptime R = 26.0
comptime SLOT = 90.0
comptime GAP = 130.0
comptime TICK = 100.0
comptime TOP = 90.0


def _name(label: List[Int]) -> String:
    var out = String("[")
    for k in range(len(label)):
        out += String("," if k else "", label[k])
    return out + "]"


def _read_before(a: List[Int], x: Float64, b: List[Int], y: Float64) -> Bool:
    """Reading order within a graph: by time, then column."""
    var s = a[len(a) - 1]
    var t = b[len(b) - 1]
    return s < t or s == t and x < y


def _born_first(a: List[Int], b: List[Int]) -> Bool:
    """Whether the birth arrow runs from a to b: the first entry that differs
    goes up, or b adds entries to a."""
    for k in range(min(len(a), len(b))):
        if a[k] != b[k]:
            return a[k] < b[k]
    return len(a) < len(b)


struct Total(Movable):
    """The merge of the walks up to G_levels."""

    var q: Causal
    var levels: Int
    var down: Dict[String, List[Int]]
    """"graph node" -> the nodes one step below it."""
    var jump: Dict[String, Int]
    """"graph node" -> the graph unfolded about it."""
    var label: List[List[Int]]
    var index: Dict[String, Int]
    var tail: List[Int]
    var head: List[Int]
    var jumps: List[Bool]
    var seen: Dict[String, Bool]
    var walks: List[String]
    """Each walk up to where it dies in G_levels."""
    var dies: List[Bool]
    """Whether some walk dies at the node."""

    def __init__(out self, levels: Int) raises:
        var q = Causal()
        q.every(levels)
        var down = Dict[String, List[Int]]()
        var jump = Dict[String, Int]()
        for i in range(1, len(q.events)):
            ref e = q.events[i]
            if e.jump:
                jump[String(q.parent[e.graph], " ", e.tail)] = e.graph
                continue
            var key = String(e.graph, " ", e.tail)
            if key not in down:
                down[key] = List[Int]()
            down[key].append(e.head)
        self.q = q^
        self.levels = levels
        self.down = down^
        self.jump = jump^
        self.label = List[List[Int]]()
        self.index = Dict[String, Int]()
        self.tail = List[Int]()
        self.head = List[Int]()
        self.jumps = List[Bool]()
        self.seen = Dict[String, Bool]()
        self.walks = List[String]()
        self.dies = List[Bool]()
        var start: List[Int] = [0]
        # the seed: nothing to step to, so the walk starts by jumping
        self._jump(0, 0, self._node(start), _name(start))

    def _node(mut self, label: List[Int]) raises -> Int:
        var name = _name(label)
        if name not in self.index:
            self.index[name] = len(self.label)
            self.label.append(label.copy())
            self.dies.append(False)
        return self.index[name]

    def _move(mut self, at: Int, graph: Int, node: Int, jumped: Bool) raises -> Int:
        """The node of the merge for `node` of `graph`, and the arrow to it."""
        var label: List[Int] = [0]
        label.extend(self.q.graphs[graph].times[node].copy())
        var to = self._node(label)
        var key = String(at, " ", to)
        if key not in self.seen:
            self.seen[key] = True
            self.tail.append(at)
            self.head.append(to)
            self.jumps.append(jumped)
        return to

    def _walk(
        mut self, graph: Int, x: Int, mut used: List[Int], at: Int, path: String,
    ) raises:
        """Every step of a walk at node x of `graph`, having been over the
        vertices `used` of the graph below."""
        for y in self.down.get(String(graph, " ", x), List[Int]()):
            var below = self.q.graphs[graph].column[y]
            var to = self._move(at, graph, y, False)
            var on = path + " " + _name(self.label[to])
            if below in used:
                self._jump(graph, y, to, on)
                continue
            used.append(below)
            self._walk(graph, y, used, to, on)
            _ = used.pop()

    def _jump(mut self, graph: Int, x: Int, at: Int, path: String) raises:
        """The walk dies at node x of `graph`, and goes on from the root of the
        graph unfolded about it."""
        self.dies[at] = at > 0
        if self.q.level[graph] == self.levels:
            self.walks.append(path)
            return
        var next = self.jump[String(graph, " ", x)]
        var to = self._move(at, next, 0, True)
        var fresh: List[Int] = [x]
        self._walk(next, 0, fresh, to, path + " jump " + _name(self.label[to]))


def draw(t: Total, path: String) raises:
    var n = len(t.label)
    var x = List[Float64](length=n, fill=0.0)
    var at = 90.0
    var heads = List[Float64]()
    # proper coordinates: a node's column is its previous vertex, the columns in
    # that graph's reading order (by time, then column)
    var order = List[Int]()  # the graph before, in reading order
    for level in range(1, t.levels + 1):
        var members = List[Int]()
        for i in range(n):
            if len(t.label[i]) != level:
                continue
            var column = 0
            if level > 1:
                var before = t.label[i].copy()
                _ = before.pop()
                var name = _name(before)
                while _name(t.label[order[column]]) != name:
                    column += 1
            x[i] = at + SLOT * Float64(column)
            var k = len(members)
            while k and _read_before(t.label[i], x[i], t.label[members[k - 1]], x[members[k - 1]]):
                k -= 1
            members.insert(k, i)
        var wide = SLOT * Float64(max(1, len(order)) - 1)
        heads.append(at + wide / 2)
        at += wide + GAP
        order = members^
    var last = 0
    for label in t.label:
        last = max(last, label[len(label) - 1])

    var colours: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    var width = max(at, 700.0)
    var foot = TOP + TICK * Float64(last) + 60
    var s = Scene()
    s.text(20, 28, String("Total unfolding to G", t.levels, ": walks only go down"), 17, INK, "start", True)
    for level in range(t.levels):
        s.text(heads[level], 56, String("G", level + 1), 15, colours[level % 5], "middle", True)
    for time in range(last + 1):
        var y = TOP + TICK * Float64(time)
        s.line(60, y, width - 20, y, INK, 0.6, "1 5", 0.3)
        s.text(20, y + 4, String("t = ", time), 12, INK, "start")

    def y(i: Int) {imm t} -> Float64:
        return TOP + TICK * Float64(t.label[i][len(t.label[i]) - 1])

    for e in range(len(t.tail)):
        var a = t.tail[e]
        var b = t.head[e]
        if not _born_first(t.label[a], t.label[b]):
            a, b = b, a
        var color = colours[(len(t.label[t.head[e]]) - 1) % 5]
        s.edge(x[a], y(a), x[b], y(b), R, color, 1.4, 8.0, "7 4" if t.jumps[e] else "")
    for i in range(n):
        var color = colours[(len(t.label[i]) - 1) % 5]
        s.circle(x[i], y(i), R, color, 2.0, "", t.dies[i])
        s.label(x[i], y(i), _name(t.label[i]), R)

    var notes: List[String] = [
        "Solid: a step down, along the graph before. Dashed circle: a walk repeats there and dies. Dashed arrow: its jump.",
        "Arrows point in birth direction. Time runs down, and it counts a walk's steps.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(width), Int(foot + 40))


def main() raises:
    var args = argv()
    var levels = atol(args[1]) if len(args) > 1 else 3
    var t = Total(levels)
    var count = List[Int](length=levels, fill=0)
    for label in t.label:
        count[len(label) - 1] += 1
    var sizes = String()
    for c in count:
        sizes += String(" ", c)
    print("nodes by graph:" + sizes + ", walks:", len(t.walks))
    if len(t.walks) <= 20:
        for walk in t.walks:
            print(walk)
    draw(t, "figures/total/total-down.svg")
