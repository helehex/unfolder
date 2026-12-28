"""Walks of the total unfolding without building any graph.

The graphs of one walk form a stack: graph k + 1 is U(graph k, roots[k]). A node
of graph k + 1 is a node of graph k and a time, and two nodes are joined when
graph k has a path of the right length (docs/total-unfolding.md). Both are looked
up on demand and remembered, so a walk only pays for what it passes.
"""

from std.random import random_ui64


struct _Level(Movable):
    """What one walk has found out about one of its graphs."""

    var root: Int
    """The node where the walk left this graph, once it has."""
    var below: List[Int]
    """Each node's node in the graph below."""
    var time: List[Int]
    var index: Dict[Int, Int]
    var near: Dict[Int, List[Int]]
    var path: Dict[Int, Bool]

    def __init__(out self):
        self.root = 0
        self.below = List[Int]()
        self.time = List[Int]()
        self.index = Dict[Int, Int]()
        self.near = Dict[Int, List[Int]]()
        self.path = Dict[Int, Bool]()


struct Walker(Movable):
    var levels: List[_Level]
    var v: Int
    """Where the walk stands, in the last graph."""
    var used: List[Int]
    """The nodes it has left in the last graph."""

    def __init__(out self):
        """At [], the one node of G_1."""
        self.levels = List[_Level]()
        self.levels.append(_Level())
        self.levels[0].below.append(0)
        self.levels[0].time.append(0)
        self.v = 0
        self.used = List[Int]()

    def _node(mut self, k: Int, below: Int, time: Int) raises -> Int:
        var key = below * 4096 + time
        ref level = self.levels[k]
        if key not in level.index:
            level.index[key] = len(level.time)
            level.below.append(below)
            level.time.append(time)
        return level.index[key]

    def neighbours(mut self, k: Int, v: Int) raises -> List[Int]:
        """The nodes joined to v in graph k + 1."""
        if k == 0:
            return List[Int]()
        if v in self.levels[k].near:
            return self.levels[k].near[v].copy()
        var u = self.levels[k].below[v]
        var s = self.levels[k].time[v]
        var root = self.levels[k - 1].root
        var d = s - self.levels[k - 1].time[root] - 1
        var closed = self.neighbours(k - 1, u)
        closed.append(u)
        var up = self.has_path(k - 1, u, d)
        var out = List[Int]()
        for w in closed:
            if up:
                out.append(self._node(k, w, s + 1))
            if d >= 1 and self.has_path(k - 1, w, d - 1):
                out.append(self._node(k, w, s - 1))
        self.levels[k].near[v] = out.copy()
        return out^

    def has_path(mut self, k: Int, target: Int, d: Int) raises -> Bool:
        """A path without repeats, of d steps, from the root of graph k + 1."""
        if k == 0:
            return d == 0
        var root = self.levels[k].root
        var gap = abs(self.levels[k].time[target] - self.levels[k].time[root])
        if gap > d or (d - gap) % 2 != 0:
            return False
        # From the graph's own root, the first node, every node is reached straight
        # down (`straight_down` in Lean).
        if root == 0 and d == self.levels[k].time[target] - self.levels[k].time[0]:
            return True
        if self._apart(k, root, target) > d:
            return False
        var key = target * 4096 + d
        if key in self.levels[k].path:
            return self.levels[k].path[key]
        var past = List[Int]()
        var found = self._search(k, root, target, d, past)
        self.levels[k].path[key] = found
        return found

    def _apart(self, var k: Int, var a: Int, var b: Int) -> Int:
        """No path from a to b in graph k + 1 is shorter. Dropping a label's last
        entry takes edges to edges or stays, so every graph below gives a bound."""
        var far = 0
        while k > 0 and a != b:
            far = max(far, abs(self.levels[k].time[a] - self.levels[k].time[b]))
            a = self.levels[k].below[a]
            b = self.levels[k].below[b]
            k -= 1
        return far

    def _search(mut self, k: Int, v: Int, target: Int, left: Int, mut past: List[Int]) raises -> Bool:
        if left == 0:
            return v == target
        if v == target or self._apart(k, v, target) > left:
            return False
        past.append(v)
        var found = False
        for w in self.neighbours(k, v):
            if w not in past and self._search(k, w, target, left - 1, past):
                found = True
                break
        _ = past.pop()
        return found

    def moves(mut self) raises -> List[Int]:
        """The open steps along the graph. The jump is one more move."""
        var open = List[Int]()
        for w in self.neighbours(len(self.levels) - 1, self.v):
            if w not in self.used:
                open.append(w)
        return open^

    def take(mut self, open: List[Int], i: Int) raises:
        """Move i of `moves()`: along the graph to open[i], or past the end, the jump."""
        var k = len(self.levels) - 1
        if i == len(open):
            var start = self.levels[k].time[self.v] + 1
            self.levels[k].root = self.v
            self.levels.append(_Level())
            self.v = self._node(k + 1, self.v, start)
            self.used = List[Int]()
        else:
            self.used.append(self.v)
            self.v = open[i]

    def step(mut self) raises:
        """One step, every open move equally likely."""
        var open = self.moves()
        self.take(open, Int(random_ui64(0, UInt64(len(open)))))

    def label(self) -> List[Int]:
        """Where the walk stands, as its list of times."""
        return self.label_of(self.v)

    def label_of(self, var v: Int) -> List[Int]:
        """The list of times of a node of the walk's graph."""
        var out = List[Int]()
        var k = len(self.levels) - 1
        while k > 0:
            out.append(self.levels[k].time[v])
            v = self.levels[k].below[v]
            k -= 1
        out.reverse()
        return out^


def walk(steps: Int) raises -> List[List[Int]]:
    """The node after each number of steps, 0 .. steps."""
    var w = Walker()
    var out = List[List[Int]]()
    out.append(w.label())
    for _ in range(steps):
        w.step()
        out.append(w.label())
    return out^


def walk_within(levels: Int) raises -> List[List[Int]]:
    """The labels a walk passes, every open move equally likely, up to the jump
    that would leave G_levels."""
    var w = Walker()
    var out: List[List[Int]] = [w.label()]
    while True:
        var open = w.moves()
        var i = Int(random_ui64(0, UInt64(len(open))))
        if i == len(open) and len(w.label()) == levels - 1:
            return out^
        w.take(open, i)
        out.append(w.label())
