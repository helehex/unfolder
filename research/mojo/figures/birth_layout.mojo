"""Nodes and edges laid out as birth trees: each edge under what its step
crossed, an edge of the graph before, or for a stay a node. Down is time."""

from std.math import sqrt

from figures.scene import Scene, INK, BLUE, GREEN, ORANGE, PURPLE
from figures.total_layout import layout
from unfolding.causal import Causal
from unfolding.total import list_text, total_unfolding

comptime SLOT = 54.0
comptime TICK = 100.0
comptime HALF = 22.0
comptime R = 18.0
comptime TOP = 90.0


struct Item(Copyable, Movable):
    """A circle (a node) or a box (an edge or jump) of the figure."""

    var event: Int
    """The event of a box, or -1 for a node."""
    var graph: Int
    var node: Int
    var time: Int
    var dead: Bool
    """A lasso, in every history that the circle stands for."""
    var children: List[Int]
    """Laid out under this item: the edges that crossed it, the node it makes
    and, from a node, the jumps."""
    var x: Float64
    def __init__(out self, event: Int, graph: Int, node: Int, time: Int):
        self.event = event
        self.graph = graph
        self.node = node
        self.time = time
        self.dead = True
        self.children = List[Int]()
        self.x = 0.0


struct Figure(Movable):
    var items: List[Item]
    var index: Dict[String, Int]
    var birth: List[Int]
    """Arrows from what a step crossed to the box of the edge it made, as pairs."""
    var ends: List[Int]
    """Arrows from a node to a box, or from a box to a node, as pairs."""
    var seen: Dict[String, Bool]
    var merged: Bool
    var stuck: Dict[String, Bool]
    """Nodes where the walk could only jump."""
    var tick: Float64
    """The height of one tick of time."""
    var beside: Dict[String, Float64]
    """For the arrow "a b" between two items of one column with others between
    them: how far to the side of the column it runs."""

    def __init__(out self, merged: Bool):
        self.items = List[Item]()
        self.index = Dict[String, Int]()
        self.birth = List[Int]()
        self.ends = List[Int]()
        self.seen = Dict[String, Bool]()
        self.merged = merged
        self.stuck = Dict[String, Bool]()
        self.tick = TICK
        self.beside = Dict[String, Float64]()

    def node(mut self, q: Causal, g: Int, v: Int) raises -> Int:
        var key = q.graphs[g].label(v) if self.merged else String("n ", g, " ", v)
        if key not in self.index:
            self.index[key] = len(self.items)
            self.items.append(Item(-1, g, v, q.graphs[g].time(v)))
        var at = self.index[key]
        self.items[at].dead = self.items[at].dead and not q.graphs[g].alive[v]
        return at

    def box(mut self, q: Causal, i: Int) raises -> Int:
        ref e = q.events[i]
        var names = q.names(i)
        var key = names[0] + names[1] if self.merged else String("e ", i)
        if key not in self.index:
            self.index[key] = len(self.items)
            self.items.append(Item(i, e.graph, e.head, q.graphs[e.graph].time(e.head)))
        return self.index[key]

    def stick(mut self, q: Causal, g: Int, v: Int, used: List[Int]) raises:
        """Notes a walk on graph g that stands at v with every neighbour used:
        any move there would close a lasso, so it can only jump."""
        ref graph = q.graphs[g]
        for k in range(len(graph.tail)):
            if graph.tail[k] == v and graph.head[k] not in used:
                return
            if graph.head[k] == v and graph.tail[k] not in used:
                return
        self.stuck[String("n ", g, " ", v)] = True

    def link(mut self, a: Int, b: Int, birth: Bool, child: Bool) raises:
        """An arrow from a to b, once; b is laid out under a if `child`."""
        var key = String(a, " ", b, " ", birth)
        if key in self.seen:
            return
        self.seen[key] = True
        if birth:
            self.birth.append(a)
            self.birth.append(b)
        else:
            self.ends.append(a)
            self.ends.append(b)
        if child:
            self.adopt(a, b)

    def adopt(mut self, a: Int, b: Int) raises:
        """Lays b out under a, if it is not under something already."""
        var under = String("under ", b)
        if under not in self.seen:
            self.seen[under] = True
            self.items[a].children.append(b)

    def build(mut self, q: Causal, levels: Int, keep: List[Bool], walk: List[Int] = List[Int]()) raises:
        """The events marked in `keep`, which must hold what each of them
        crosses and an edge into the node it leaves. Nodes are drawn to
        G_levels. The events of `walk`, one for each of its steps in order, are
        drawn where that walker takes them: step n at time n, the node reached
        below the node left, even when it goes back along the edge. Arrows keep
        the edge's birth direction, x to box to y, whichever way that is."""
        var back = List[Bool](length=len(q.events), fill=False)
        var reached = List[Int](length=len(walk), fill=0)
        var graph = 0
        var at = 0
        var used: List[Int] = [0]
        for n in range(len(walk)):
            ref e = q.events[walk[n]]
            back[walk[n]] = not e.jump and e.graph == graph and e.head == at
            if e.jump:
                self.stick(q, graph, at, used)
                used = List[Int]()
            graph = e.graph
            at = e.tail if back[walk[n]] else e.head
            used.append(at)
            reached[n] = at
        if len(walk):
            self.stick(q, graph, at, used)
        _ = self.node(q, 0, 0)
        # for each box: it, what was crossed to make it (-1 for a jump), and the
        # nodes at its ends, left and made (-1 where not drawn)
        var made = List[List[Int]]()
        for i in range(1, len(q.events)):
            if not keep[i]:
                continue
            ref e = q.events[i]
            var shown = e.level <= levels  # whether the nodes of its graph are drawn
            if e.jump:
                if shown:
                    var box = self.box(q, i)
                    self.link(self.node(q, q.parent[e.graph], e.tail), box, False, True)
                    self.link(box, self.node(q, e.graph, e.head), False, True)
                    made.append([box, -1, self.node(q, q.parent[e.graph], e.tail), self.node(q, e.graph, e.head)])
                continue
            var box = self.box(q, i)
            var crossed: Int
            if e.walked >= 0:
                crossed = self.box(q, e.walked)
            else:
                var below = q.parent[e.graph]
                crossed = self.node(q, below, q.graphs[e.graph].column[e.tail])
            self.link(crossed, box, True, True)
            made.append([box, crossed, -1, -1])
            if shown:
                var tail = self.node(q, e.graph, e.tail)
                var head = self.node(q, e.graph, e.head)
                self.link(tail if q.forwards(i) else head, box, False, False)
                self.link(box, head if q.forwards(i) else tail, False, False)
                self.adopt(box, tail if back[i] else head)  # the node reached
                made[len(made) - 1][2] = tail
                made[len(made) - 1][3] = head

        var walked: List[Int] = [0]  # the items the walker's steps hold
        for n in range(len(walk)):
            var box = self.box(q, walk[n])
            self.items[box].time = n + 1
            walked.append(box)
            if q.events[walk[n]].level <= levels:
                var node = self.node(q, q.events[walk[n]].graph, reached[n])
                self.items[node].time = n + 1
                walked.append(node)
        if len(walk):
            self._sink(made, walked)

        # a node nothing drawn leads into goes over the edge that leaves it
        for k in range(len(self.ends) // 2):
            var a = self.ends[2 * k]
            if a and self.items[a].event < 0:
                self.adopt(self.ends[2 * k + 1], a)

    def _sink(mut self, made: List[List[Int]], walked: List[Int]) raises:
        """A walker may reach a node long after its time, so whatever that node
        causes moves down with it: every other box below what was crossed and
        the node it grows from, and the node it makes below it."""
        var moved = True
        while moved:
            moved = False
            for item in made:
                var box = item[0]
                if box in walked:
                    continue
                var time = self.items[box].time
                for cause in [item[1], item[2]]:
                    if cause >= 0:
                        time = max(time, self.items[cause].time + 1)
                if time > self.items[box].time:
                    self.items[box].time = time
                    moved = True
                var node = item[3]
                if node >= 0 and node not in walked and self.items[node].time < time:
                    self.items[node].time = time
                    moved = True
        for item in made:
            var y = self.y(item[0])
            if item[1] >= 0 and self.y(item[1]) >= y:
                raise Error("an edge is drawn above the edge it walked")
            if item[0] not in walked and item[2] >= 0 and self.y(item[2]) >= y:
                raise Error("an edge is drawn above the node it grows from")

    def colex(self, q: Causal) -> List[Int]:
        """The place of each item in colex order: labels are compared from
        their last entries, and an edge by the later of its ends, then the
        earlier."""
        var keys = List[List[Int]]()
        for item in self.items:
            ref g = q.graphs[item.graph]
            if item.event < 0:
                keys.append(_reversed(g.times[item.node]))
                continue
            ref e = q.events[item.event]
            var left = q.graphs[q.parent[e.graph] if e.jump else e.graph].times[e.tail].copy()
            var a = _reversed(left)
            var b = _reversed(g.times[e.head])
            if _before(a, b):
                a, b = b.copy(), a.copy()
            # -1 ends the later label, so that a shorter one still comes first
            a.append(-1)
            a.extend(b^)
            keys.append(a^)
        var rank = List[Int]()
        for i in range(len(keys)):
            var before = 0
            for j in range(len(keys)):
                before += Int(_before(keys[j], keys[i]) or (j < i and not _before(keys[i], keys[j])))
            rank.append(before)
        return rank^

    def place(mut self, i: Int, mut slot: Int):
        """A column for each leaf, a parent in the middle of its children."""
        var children = self.items[i].children.copy()
        if len(children) == 0:
            self.items[i].x = 90.0 + SLOT * Float64(slot)
            slot += 1
            return
        for c in children:
            self.place(c, slot)
        self.items[i].x = (self.items[children[0]].x + self.items[children[len(children) - 1]].x) / 2

    def place_colex(mut self, q: Causal, depth: Int) raises:
        """A merged total graph to G_depth in the total unfolding's columns: a
        node where that figure has it, a box midway between its ends, the boxes
        of one row then moved apart in the same order."""
        var levels = total_unfolding(depth)
        var columns = layout(levels, depth, 90.0, 3.5 * SLOT, 3 * SLOT)
        self.tick = 2.4 * TICK
        var at = Dict[String, Float64]()
        for k in range(depth):
            for a in range(levels[k].size()):
                at[list_text(levels[k].words[a]).replace(" ", "")] = columns.x[k][a]
        for i in range(len(self.items)):
            ref item = self.items[i]
            if item.event < 0:
                self.items[i].x = at[q.graphs[item.graph].label(item.node).replace(" ", "")]
        var rows = Dict[Int, List[Int]]()
        for i in range(len(self.items)):
            if self.items[i].event < 0:
                continue
            var ends = 0.0
            var count = 0
            for k in range(len(self.ends) // 2):
                var a = self.ends[2 * k]
                var b = self.ends[2 * k + 1]
                if a == i or b == i:
                    ends += self.items[b if a == i else a].x
                    count += 1
            self.items[i].x = ends / Float64(count)
            var row = self.row(i)
            if row not in rows:
                rows[row] = List[Int]()
            rows[row].append(i)
        for entry in rows.items():
            self._spread(entry.value, 1.2 * SLOT)

    def _spread(mut self, row: List[Int], gap: Float64):
        """Moves the items of one row at least `gap` apart, keeping their order
        and moving them as little as possible (pool adjacent violators)."""
        var order = List[Int]()
        for i in row:
            var k = len(order)
            while k and self.items[order[k - 1]].x > self.items[i].x:
                k -= 1
            order.insert(k, i)
        # runs of touching items: their length, and the sum of where each
        # would put the run's first
        var size = List[Int]()
        var sum = List[Float64]()
        for n in range(len(order)):
            size.append(1)
            sum.append(self.items[order[n]].x)
            while len(size) > 1:
                var last = len(size) - 1
                var before = sum[last - 1] / Float64(size[last - 1])
                if before + gap * Float64(size[last - 1]) <= sum[last] / Float64(size[last]):
                    break
                var more = size.pop()
                var total = sum.pop()
                sum[last - 1] += total - gap * Float64(more * size[last - 1])
                size[last - 1] += more
        var n = 0
        for r in range(len(size)):
            var first = sum[r] / Float64(size[r])
            for m in range(size[r]):
                self.items[order[n]].x = first + gap * Float64(m)
                n += 1

    def row(self, i: Int) -> Int:
        return 2 * self.items[i].time - Int(self.items[i].event >= 0)

    def paint(
        self, mut s: Scene, q: Causal, roots: Bool = True, lassos: Bool = True,
        tint: List[String] = List[String](),
    ) raises:
        """The arrows and then the shapes; with `roots` each box of a graph past G2
        has its root under it. With `lassos`, a node nothing grows from is
        dashed; without, a node where the walk drawn could only jump. A `tint`,
        one colour for each item, replaces the colours of the graphs: an arrow
        through a box takes the box's colour, and an arrow from what was crossed
        is a cause, blue unless it leads to or from grey. Coloured arrows go on
        top."""
        for top in [False, True]:
            for k in range(len(self.ends) // 2):
                var a = self.ends[2 * k]
                var b = self.ends[2 * k + 1]
                var box = b if self.items[b].event >= 0 else a
                var color = tint[box] if len(tint) else INK
                if (color != INK) == top:
                    var faint = 0.55 if len(tint) and not top else 1.0
                    arrow(s, self, a, b, color, 1.8 if top else 0.8, "7 4" if q.events[self.items[box].event].jump else "", faint)
            for k in range(len(self.birth) // 2):
                var a = self.birth[2 * k]
                var b = self.birth[2 * k + 1]
                var color = colour(q.events[self.items[b].event].level)
                if len(tint):
                    color = BLUE if tint[a] != INK and tint[b] != INK else INK
                if len(tint) == 0 and not top or len(tint) and (color != INK) == top:
                    var faint = 0.55 if len(tint) and not top else 1.0
                    arrow(s, self, a, b, color, 1.8 if len(tint) and top else 0.8 if len(tint) else 1.3, "", faint)
        for i in range(len(self.items)):
            ref item = self.items[i]
            var x = item.x
            var y = self.y(i)
            var color = tint[i] if len(tint) else colour(q.level[item.graph])
            var width = 2.6 if len(tint) and color != INK else 1.0 if len(tint) else 0.0
            ref g = q.graphs[item.graph]
            if item.event < 0:
                s.circle(x, y, R, color, width if width else 2.0, "", item.dead if lassos else String("n ", item.graph, " ", item.node) in self.stuck)
                s.label(x, y, g.label(item.node).replace(" ", ""), R)
                continue
            ref e = q.events[item.event]
            var names = q.names(item.event)
            var l = x - HALF
            var r = x + HALF
            var t = y - HALF
            var b = y + HALF
            s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), color, width if width else 1.5, "7 4" if e.jump else "")
            s.text(x, y - 3, names[0].replace(" ", ""), 8, color)
            s.text(x, y + 11, names[1].replace(" ", ""), 8, color)
            if roots and e.level > 2 and not self.merged:
                var root = g_root(q, e.graph)
                s.text(x, b + 9, "root " + root, 7, INK)

    def y(self, i: Int) -> Float64:
        """A node at its time, a box halfway between the times of its ends."""
        var half = 0.5 if self.items[i].event >= 0 else 0.0
        return TOP + self.tick * (Float64(self.items[i].time) - half)


def _reversed(label: List[Int]) -> List[Int]:
    var out = List[Int]()
    for k in range(len(label)):
        out.append(label[len(label) - 1 - k])
    return out^


def _before(a: List[Int], b: List[Int]) -> Bool:
    """Lexicographic order."""
    for k in range(min(len(a), len(b))):
        if a[k] != b[k]:
            return a[k] < b[k]
    return len(a) < len(b)


def colour(level: Int) -> String:
    var all: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    return all[(level - 1) % len(all)]


def arrow(
    mut s: Scene, f: Figure, a: Int, b: Int, color: String, width: Float64, dash: String,
    opacity: Float64 = 1.0,
) raises:
    """A straight arrow from the rim of item a to the rim of item b; one listed
    in `beside` curves round to that side."""
    var x = f.items[a].x
    var y = f.y(a)
    var dx = f.items[b].x - x
    var dy = f.y(b) - y
    var side = f.beside.get(String(a, " ", b), 0.0)
    if side != 0:
        var sign = 1.0 if side > 0 else -1.0
        var from_ = x + sign * (HALF if f.items[a].event >= 0 else R)
        var to = x + sign * (HALF if f.items[b].event >= 0 else R)
        # the curve peaks three quarters of the way to its control points
        var out = x + side * 4 / 3
        s.path(String("M ", from_, " ", y, " C ", out, " ", y, " ", out, " ", y + dy, " ", to, " ", y + dy), color, width, dash, opacity)
        s.head(to, y + dy, -sign, 0.0, color, 6.0)
        return
    var length = sqrt(dx * dx + dy * dy)
    var far = max(abs(dx), abs(dy))
    var from_ = HALF / far if f.items[a].event >= 0 else R / length
    var to = HALF / far if f.items[b].event >= 0 else R / length
    s.edge(x + dx * from_, y + dy * from_, x + dx - dx * to, y + dy - dy * to, 0, color, width, 6.0, dash, opacity)


def g_root(q: Causal, g: Int) -> String:
    return q.graphs[q.parent[g]].label(q.root[g]).replace(" ", "")
