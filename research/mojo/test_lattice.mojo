"""Checks of docs/rule/lattice.md: every rule's graphs are cuts of one lattice, its
distance, and stored histories under other rules.

Run from research/: mojo run -I mojo mojo/test_lattice.mojo
"""

from std.subprocess import run
from std.testing import assert_equal, assert_true

from unfolding.lattice import is_step, distance
from unfolding.repeats import Adj, Rule, Runs, Trail, EdgeBirth, Both, advance, stopping_time
from unfolding.store import history_graph_under
from unfolding.total import total_under


def cuts[R: Rule](var rule: R, graphs: Int) raises:
    """Along a history that moves its root about, every edge is a lattice step."""
    var g: Adj = [List[Int]()]
    var words: List[List[Int]] = [List[Int]()]
    for k in range(1, graphs):
        var root = (len(g) - 1) // 2 if k % 2 else len(g) - 1
        var step = advance(g, rule, root)
        var next = List[List[Int]]()
        for i in range(len(step.vertex)):
            var word = words[step.vertex[i]].copy()
            word.append(step.depth[i])
            next.append(word^)
        words = next^
        for a in range(len(g)):
            for b in g[a]:
                assert_true(is_step(words[a], words[b]), rule.name() + " leaves the lattice")


def distances() raises:
    """`distance` against a search over the points with entries up to `top`."""
    var top = 7
    var points: List[List[Int]] = [List[Int]()]
    for _ in range(3):
        var next = List[List[Int]]()
        for w in points:
            for d in range(w[len(w) - 1] if w else 0, top + 1):
                var x = w.copy()
                x.append(d)
                next.append(x^)
        points = next^
    var far = List[Int](length=len(points), fill=-1)
    far[0] = 0  # the origin, first in this order
    var queue: List[Int] = [0]
    var head = 0
    while head < len(queue):
        var a = queue[head]
        head += 1
        for b in range(len(points)):
            if far[b] < 0 and is_step(points[a], points[b]):
                far[b] = far[a] + 1
                queue.append(b)
    for b in range(len(points)):
        assert_equal(far[b], distance(points[0], points[b]))


def stored[R: Rule](store: String, rule: R, steps: Int) raises:
    """A history written to the store reads back as the one built."""
    var roots = List[String]()
    var word = String("")
    for _ in range(steps):
        word += "0"
        roots.append(word)
    var first = rule.copy()
    var second = rule.copy()
    var written = history_graph_under(store, roots, first)
    var read = history_graph_under(store, roots, second)
    var g: Adj = [List[Int]()]
    var here = rule.copy()
    for _ in range(steps):
        _ = advance(g, here, 0)
    assert_equal(written.graph.size(), len(g))
    assert_equal(read.graph.size(), len(g))
    for a in range(len(g)):
        assert_equal(len(read.graph.adj[a]), len(g[a]))
        for b in g[a]:
            assert_true(read.graph.has_edge(a, b), rule.name() + " reads back differently")


def clocks() raises:
    """Both total unfoldings lie in the lattice, and with free jumps the standard
    clock's labels never decrease along a label."""
    for keep in [True, False]:
        var levels = total_under(4, Runs(1), keep)
        for level in levels:
            for e in range(len(level.tail)):
                assert_true(is_step(level.words[level.tail[e]], level.words[level.head[e]]))
            for word in level.words:
                if keep:
                    for i in range(1, len(word)):
                        # entry i counts i + 1 jumps: free jumps take them off
                        assert_true(word[i] - (i + 1) >= word[i - 1] - i)


def stops() raises:
    """On one graph, the rules differ only in when they stop a walk."""
    var g: Adj = [List[Int]()]
    var birth = EdgeBirth()
    for _ in range(3):
        _ = advance(g, birth, 0)
    var walks: List[List[Int]] = [[0]]
    for _ in range(6):
        var next = List[List[Int]]()
        for walk in walks:
            var at = walk[len(walk) - 1]
            var near = g[at].copy()
            near.append(at)
            for w in near:
                var longer = walk.copy()
                longer.append(w)
                next.append(longer^)
        walks = next^
        for walk in walks:
            var node = stopping_time(g, walk, Runs(1))
            var edge = stopping_time(g, walk, Trail())
            var born = stopping_time(g, walk, birth)
            assert_equal(stopping_time(g, walk, Both(Runs(1), birth.copy())), min(node, born))
            assert_true(born <= edge, "an edge is born once")
            assert_true(node <= edge, "a repeated edge repeats a vertex")


def main() raises:
    clocks()
    stops()
    cuts(Runs(1), 6)
    cuts(Trail(), 4)
    cuts(EdgeBirth(), 4)
    cuts(Both(Runs(1), EdgeBirth()), 7)
    cuts(Runs(3), 4)
    distances()
    var store = String(run("mktemp -d").strip())
    stored(store, Runs(1), 4)
    stored(store, Trail(), 3)  # G5 is past the search's budget
    stored(store, EdgeBirth(), 4)
    stored(store, Both(Runs(1), EdgeBirth()), 7)
    _ = run("rm -r '" + store + "'")
    print("lattice checks pass")
