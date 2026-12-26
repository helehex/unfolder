"""Graphs of a history with their depth words, ready to draw.

A node's column is the vertex of the previous graph it lies over, and `unfold`
numbers vertices by depth and then by column, so columns come in colex order.
Arrows are birth arrows: the first letter that differs increases.
"""

from unfolding.graph import Graph, unfold


struct Step(Copyable, Movable):
    var words: List[List[Int]]
    var names: List[String]
    var column: List[Int]
    var depth: List[Int]
    var copied: List[Bool]
    var alive: List[Bool]
    var tail: List[Int]
    var head: List[Int]

    def __init__(out self):
        """G1."""
        self.words = [[0]]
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
        for i in range(self.size()):
            if self.names[i] == name:
                return i
        raise Error("no node " + name)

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
    var u = unfold(g.graph(), root)
    var s = Step()
    s.words = List[List[Int]]()
    s.names = List[String]()
    s.column = u.vertex.copy()
    s.depth = u.depth.copy()
    s.copied = u.copy.copy()
    s.alive = u.alive.copy()
    for i in range(len(u.depth)):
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


def history(roots: List[String]) raises -> List[Step]:
    """G1 and then one graph for each named root."""
    var out = List[Step]()
    out.append(Step())
    for r in roots:
        var last = out[len(out) - 1].copy()
        out.append(next_step(last, last.find(r)))
    return out^


def within(g: Step, radius: Int) -> Step:
    """The nodes of depth <= radius and the edges between them.

    Columns still refer to the graph g was unfolded from.
    """
    var s = Step()
    s.words = List[List[Int]]()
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
