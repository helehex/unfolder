"""Graphs of a history with their depth words and birth arrows.

A node's column is the vertex of the previous graph it lies over, and `unfold`
numbers vertices by depth and then by column, so columns come in colex order.
Arrows are birth arrows: the first letter that differs increases.
"""

from unfolding.graph import Graph, Unfolding, unfold, unfold_from
from unfolding.store import MOST_NODES, lengths_for, next_size, parse_word, word_text


struct Step(Copyable, Movable):
    var words: List[List[Int]]
    """Depth words, one depth for each graph of the history. Proofs, the store
    and Lean use these."""
    var times: List[List[Int]]
    """The same nodes as lists of times, as in the total unfolding
    (docs/rule/notation.md): the root is [] and each entry is a clock tick."""
    var names: List[String]
    """The depth words as text, to pick nodes by."""
    var column: List[Int]
    var depth: List[Int]
    var copied: List[Bool]
    var alive: List[Bool]
    var tail: List[Int]
    var head: List[Int]

    def __init__(out self):
        """G1."""
        self.words = [[0]]
        self.times = [List[Int]()]
        self.names = [String("0")]
        self.column = [0]
        self.depth = [0]
        self.copied = [True]
        self.alive = [True]
        self.tail = List[Int]()
        self.head = List[Int]()

    def size(self) -> Int:
        return len(self.depth)

    def width(self) -> Int:
        var m = 0
        for c in self.column:
            m = max(m, c)
        return m + 1

    def height(self) -> Int:
        var m = 0
        for d in self.depth:
            m = max(m, d)
        return m + 1

    def graph(self) -> Graph:
        var g = Graph(self.size())
        for e in range(len(self.tail)):
            g.add_edge(self.tail[e], self.head[e])
        return g^

    def find(self, name: String) raises -> Int:
        """The node with this name: "0110", or dotted as "0.1.1.0"."""
        var dotted = "." in name
        var found = -1
        for i in range(self.size()):
            var mine = self.label(i).replace(" ", "") if name.startswith("[") else (
                word_text(self.words[i]) if dotted else self.names[i]
            )
            if mine == (name.replace(" ", "") if name.startswith("[") else name):
                if found >= 0:
                    raise Error(name + " names two nodes; put dots between the letters")
                found = i
        if found < 0:
            raise Error("no node " + name)
        return found

    def node(self, times: List[Int]) -> Int:
        """The node with this list of times, or -1."""
        for v in range(self.size()):
            if self.times[v] == times:
                return v
        return -1

    def label(self, v: Int) -> String:
        """The node as a list of times, such as [2,3,4]."""
        var out = String("[")
        for i in range(len(self.times[v])):
            out += (", " if i > 0 else "") + String(self.times[v][i])
        return out + "]"

    def named(self, v: Int, name: String) -> Bool:
        """Whether name is this node's depth word or its list of times."""
        if name.startswith("["):
            return self.label(v).replace(" ", "") == name.replace(" ", "")
        return self.names[v] == name

    def time(self, v: Int) -> Int:
        """The tick at which the node is reached: its label's last entry."""
        return self.times[v][len(self.times[v]) - 1] if len(self.times[v]) else 0

    def is_copy_edge(self, e: Int) -> Bool:
        return self.copied[self.tail[e]] and self.copied[self.head[e]]

    def merge(self, v: Int) -> Bool:
        """Two or more neighbours one depth earlier."""
        var earlier = 0
        for e in range(len(self.tail)):
            var a = self.tail[e]
            var b = self.head[e]
            if (a == v and self.depth[b] < self.depth[v]) or (
                b == v and self.depth[a] < self.depth[v]
            ):
                earlier += 1
        return earlier >= 2

    def common(self, e: Int) -> Int:
        """Length of the common prefix of the two words of edge e."""
        var a = self.tail[e]
        var b = self.head[e]
        var k = 0
        while k < len(self.words[a]) and self.words[a][k] == self.words[b][k]:
            k += 1
        return k


def _before(a: List[Int], b: List[Int]) -> Bool:
    for i in range(len(a)):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def next_step(g: Step, root: Int) -> Step:
    return _named(g, unfold(g.graph(), root))


def _named(g: Step, u: Unfolding) -> Step:
    """The unfolding u of g with its words and birth arrows."""
    var s = Step()
    s.words = List[List[Int]]()
    s.times = List[List[Int]]()
    s.names = List[String]()
    s.column = u.vertex.copy()
    s.depth = u.depth.copy()
    s.copied = u.copy.copy()
    s.alive = u.alive.copy()
    # The new graph starts one tick after the walk reaches its root.
    var start = 0
    for i in range(len(u.depth)):
        if u.depth[i] == 0:
            start = g.time(u.vertex[i]) + 1
    for i in range(len(u.depth)):
        var t = g.times[u.vertex[i]].copy()
        t.append(start + u.depth[i])
        s.times.append(t^)
        var w = g.words[u.vertex[i]].copy()
        w.append(u.depth[i])
        s.words.append(w^)
        s.names.append(g.names[u.vertex[i]] + String(u.depth[i]))
    for a in range(len(u.depth)):
        for b in u.graph.adj[a]:
            # Each edge once, pointing the way it was born.
            if _before(s.words[a], s.words[b]):
                s.tail.append(a)
                s.head.append(b)
    return s^


def _walk_on(
    mut walk: List[List[Int]], graphs: List[Step], at: Int, seen: List[Int],
    repeated: Bool, levels: Int, mut out: List[List[List[Int]]],
):
    """Every walk of the total unfolding with no graph past G_levels, from `walk`
    on. It stands at `at` of graphs[-1] = U(G, x); `seen` are the vertices of G
    it has been over, and after a repeat it can only jump."""
    ref h = graphs[len(graphs) - 1]
    for e in range(len(h.tail) if not repeated else 0):
        var v = -1
        if h.tail[e] == at and h.depth[h.head[e]] > h.depth[at]:
            v = h.head[e]
        elif h.head[e] == at and h.depth[h.tail[e]] > h.depth[at]:
            v = h.tail[e]
        if v < 0:
            continue
        walk.append(h.times[v].copy())
        out.append(walk.copy())
        var now = seen.copy()
        now.append(h.column[v])
        _walk_on(walk, graphs, v, now, h.column[v] in seen, levels, out)
        _ = walk.pop()
    if len(graphs) < levels:
        var more = graphs.copy()
        more.append(next_step(h, at))
        ref top = more[len(more) - 1]
        for v in range(top.size()):
            if top.depth[v] == 0:
                walk.append(top.times[v].copy())
                out.append(walk.copy())
                _walk_on(walk, more, v, [top.column[v]], False, levels, out)
                _ = walk.pop()


def every_walk(levels: Int) -> List[List[List[Int]]]:
    """Every walk of the total unfolding with no graph past G_levels, each the
    labels it passes."""
    var walk: List[List[Int]] = [List[Int]()]
    var out = List[List[List[Int]]]()
    _walk_on(walk, [Step()], 0, [], True, levels, out)
    return out^


def history(roots: List[String], store: String = "") raises -> List[Step]:
    """G1 and then one graph for each named root.

    With a store, paths are searched for only where it has no record, and a
    graph above the size limit is refused before it is built.
    """
    var out = List[Step]()
    out.append(Step())
    var so_far = List[String]()
    for r in roots:
        var last = out[len(out) - 1].copy()
        var root = last.find(r)
        if store == "":
            out.append(next_step(last, root))
            continue
        so_far.append(word_text(last.words[root]))
        var g = last.graph()
        var lengths = lengths_for(store, so_far, g, root)
        var size = next_size(g, lengths)
        if not lengths.exact() or size.nodes > MOST_NODES:
            raise Error(
                "G" + String(len(so_far) + 1) + " cannot be drawn: it is "
                + ("not known exactly" if not lengths.exact() else "too large")
            )
        out.append(_named(last, unfold_from(g, root, lengths.table())))
    return out^


def within(g: Step, radius: Int) -> Step:
    """The nodes of depth <= radius and the edges between them.

    Columns still refer to the graph g was unfolded from.
    """
    var s = Step()
    s.words = List[List[Int]]()
    s.times = List[List[Int]]()
    s.names = List[String]()
    s.column = List[Int]()
    s.depth = List[Int]()
    s.copied = List[Bool]()
    s.alive = List[Bool]()
    var index = List[Int](length=g.size(), fill=-1)
    for v in range(g.size()):
        if g.depth[v] <= radius:
            index[v] = s.size()
            s.words.append(g.words[v].copy())
            s.times.append(g.times[v].copy())
            s.names.append(g.names[v])
            s.column.append(g.column[v])
            s.depth.append(g.depth[v])
            s.copied.append(g.copied[v])
            s.alive.append(g.alive[v])
    for e in range(len(g.tail)):
        var a = index[g.tail[e]]
        var b = index[g.head[e]]
        if a >= 0 and b >= 0:
            s.tail.append(a)
            s.head.append(b)
    return s^



def limit_ball(radius: Int, mut root: Int) -> Step:
    """The ball of this radius in the limit graph of 01^w, with its next root.

    Paths of length < radius stay inside the ball of radius - 1, so each step
    unfolds only that. Enough steps make the ball stop changing.
    """
    var ball = Step()
    root = 0
    for _ in range(radius + 3):
        var inner = within(ball, radius - 1)
        # `within` keeps the order, and the root is at depth <= 1.
        var next = within(next_step(inner, root), radius)
        for v in range(next.size()):
            if next.column[v] == root and next.depth[v] == 1:
                root = v
                break
        ball = next^
    return ball^
