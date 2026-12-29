"""Walks of the total unfolding without building any graph.

The graphs of one walk form a stack: graph k + 1 is U(graph k, roots[k]). A node
of graph k + 1 is a node of graph k and a time, and two nodes are joined when
graph k has a path of the right length (docs/rule/total-unfolding.md). Both are looked
up on demand and remembered, so a walk only pays for what it passes.
"""

from std.random import random_ui64

comptime _WIDTH = 1 << 32
"""Room for a time, or a number of steps, in a table's key `node * _WIDTH + time`.
Node ids stay under 2^31, past what memory holds."""


struct _Level(Copyable, Movable):
    """What one walk has found out about one of its graphs."""

    var root: Int
    """The node the walk ran along this graph from, once it has left it."""
    var below: List[Int]
    """Each node's node in the graph before."""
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


struct Walker(Copyable, Movable):
    """One walk of the total unfolding (docs/rule/total-unfolding.md).

    `moves()` is proved to give the rule's moves, each once: `exact_moves` in
    lean/Unfolding/Walker.lean, of a model that `mojo run tasks.mojo check-walker`
    compares with this code, node for node. Change the two together.

    It runs along a graph G from a node x, recording itself in H = U(G, x): each
    step goes to G's end vertex or a neighbour, one row down H. The first repeat
    ends the path. From any node y of H, and after a repeat only so, it jumps:
    G becomes H, x becomes y. Every move takes one tick.
    """

    var levels: List[_Level]
    """The graphs so far; the walk runs along the last."""
    var path: List[Int]
    """The nodes of that graph the walk has been over, the last one where it
    stands. Empty at the start, before the walk is on any graph."""
    var repeated: Bool
    var time: Int
    """The moves made."""

    def __init__(out self):
        """At [], the one node of G_1."""
        self.levels = List[_Level]()
        self.levels.append(_Level())
        self.levels[0].below.append(0)
        self.levels[0].time.append(0)
        self.path = List[Int]()
        self.repeated = False
        self.time = 0

    def _node(mut self, k: Int, below: Int, time: Int) raises -> Int:
        var key = below * _WIDTH + time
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
        # From the graph's own root every node is reached straight down
        # (`straight_down` in Lean).
        var above = self.levels[k - 1].root
        var top = self.levels[k - 1].time[above] + 1
        if self.levels[k].time[root] == top and d == self.levels[k].time[target] - top:
            return True
        if self._apart(k, root, target) > d:
            return False
        var key = target * _WIDTH + d
        if key in self.levels[k].path:
            return self.levels[k].path[key]
        var past = List[Int]()
        var found = self._search(k, root, target, d, past)
        self.levels[k].path[key] = found
        return found

    def _apart(self, var k: Int, var a: Int, var b: Int) -> Int:
        """No path from a to b in graph k + 1 is shorter. Dropping a label's last
        entry takes edges to edges or stays, so every graph before gives a bound."""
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
        """The nodes of G a step may go to: none before the first jump, or after
        a repeat. The jump is one more move."""
        if self.time + 1 >= _WIDTH:
            raise Error("walker: times no longer fit the table keys")
        if not self.path or self.repeated:
            return List[Int]()
        var v = self.path[len(self.path) - 1]
        var open = self.neighbours(len(self.levels) - 1, v)
        open.append(v)  # a stay
        return open^

    def take(mut self, open: List[Int], i: Int) raises:
        """Move i of `moves()`: a step to open[i], or past the end, the jump."""
        if i < len(open):
            self.repeated = open[i] in self.path
            self.path.append(open[i])
        elif not self.path:
            self.path = [0]
        else:
            var k = len(self.levels) - 1
            var v = self.path[len(self.path) - 1]
            self.levels[k].root = self.path[0]
            self.levels.append(_Level())
            self.path = [self._node(k + 1, v, self.time)]
            self.repeated = False
        self.time += 1

    def step(mut self) raises:
        """One move, every open move equally likely."""
        var open = self.moves()
        self.take(open, Int(random_ui64(0, UInt64(len(open)))))

    def label(self) -> List[Int]:
        """Where the walk stands, as its list of times: the node of G below it,
        and the time."""
        if not self.path:
            return List[Int]()
        var v = self.path[len(self.path) - 1]
        var out = List[Int]()
        var k = len(self.levels) - 1
        while k > 0:
            out.append(self.levels[k].time[v])
            v = self.levels[k].below[v]
            k -= 1
        out.reverse()
        out.append(self.time)
        return out^


def walk(steps: Int) raises -> List[List[Int]]:
    """The node after each number of moves, 0 .. steps."""
    var w = Walker()
    var out: List[List[Int]] = [w.label()]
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
