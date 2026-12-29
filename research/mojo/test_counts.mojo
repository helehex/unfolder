"""Checks of the walk counts of docs/rule/lattice.md: `unfolding/counts.mojo`
against graphs built from the definition of U with no walk stopped, and against
every walk of the total unfolding.

Run from research/: mojo run -I mojo mojo/test_counts.mojo
"""

from std.testing import assert_equal, assert_true

from unfolding.counts import (
    Region, CHAMBER, ORTHANT, lattice_steps, deep_bases, reset_count, clocked_counts, returns,
)
from unfolding.lattice import is_step


struct Built(Movable):
    """G_(k+1) of the always-origin history with no walk stopped, to a depth:
    each node's word of k depths and the walks from the root to it."""

    var words: List[List[Int]]
    var adj: List[List[Int]]
    var walks: List[Int]

    def __init__(out self, var words: List[List[Int]], var adj: List[List[Int]], var walks: List[Int]):
        self.words = words^
        self.adj = adj^
        self.walks = walks^


def unfold_free(g: Built, depth: Int) -> Built:
    """U(g, origin) from the definition: (u, d) - (w, d + 1) for w equal or next
    to u, whenever some walk of length d ends at u."""
    var words = List[List[Int]]()
    var vertex = List[Int]()
    var at = List[List[Int]]()  # node of (v, d), or -1
    var walks = List[Int]()
    var adj = List[List[Int]]()
    for _ in range(len(g.words)):
        at.append(List[Int](length=depth + 1, fill=-1))

    def add(v: Int, d: Int) {mut words, mut vertex, mut walks, mut adj, mut at, imm g}:
        var word = g.words[v].copy()
        word.append(d)
        at[v][d] = len(words)
        words.append(word^)
        vertex.append(v)
        walks.append(0)
        adj.append(List[Int]())

    add(0, 0)
    walks[0] = 1
    var head = 0
    while head < len(words):
        var u = vertex[head]
        var d = words[head][len(words[head]) - 1]
        if d < depth:
            var next: List[Int] = [u]
            for w in g.adj[u]:
                next.append(w)
            for w in next:
                if at[w][d + 1] < 0:
                    add(w, d + 1)
                var n = at[w][d + 1]
                adj[head].append(n)
                adj[n].append(head)
                walks[n] += walks[head]
        head += 1
    return Built(words^, adj^, walks^)


def built() raises:
    """G2, G3, G4: the nodes are the chamber, the edges the lattice's, and the
    walk counts are P applied to the origin."""
    var depth = 7
    var g = Built([List[Int]()], [List[Int]()], [1])
    for k in range(1, 4):
        g = unfold_free(g, depth)
        var region = Region(k - 1, depth + 1, CHAMBER)
        var now = List[Int](length=region.size(), fill=0)
        var next = now.copy()
        now[0] = 1
        var nodes = 0
        for d in range(depth + 1):
            for i in range(len(g.words)):
                if g.words[i][k - 1] == d:
                    var head = List[Int]()
                    for j in range(k - 1):
                        head.append(g.words[i][j])
                    assert_equal(g.walks[i], now[region.index(head)])
                    nodes += 1
            region.spread(now, next)
            swap(now, next)
        assert_equal(nodes, Region(k, depth + 1, CHAMBER).size())
        for a in range(len(g.words)):
            for b in g.adj[a]:
                assert_true(is_step(g.words[a], g.words[b]), "leaves the lattice")


def every_walk(label: List[Int], reset: Bool, moves: Int, most: Int, mut ends: Dict[String, Int], level: Int) raises:
    """Every walk of the total unfolding with no walk stopped, jumps free: a
    move is a step, (v, d) to (w, d + 1), or a jump, which adds an entry. Counts
    the labels of length `level` met, by label."""
    var k = len(label)
    if k == level:
        var key = String()
        for x in label:
            key += String(x) + " "
        ends[key] = ends.get(key, 0) + 1
    if k < level:
        var longer = label.copy()
        longer.append(0 if reset else (label[k - 1] if k else 0))
        every_walk(longer, reset, moves, most, ends, level)
    if k and moves < most:
        for step in lattice_steps(k - 1):
            var next = List[Int]()
            var inside = True
            for i in range(k - 1):
                next.append(label[i] + step[i])
                inside = inside and next[i] >= 0
                if not reset and i:
                    inside = inside and next[i - 1] <= next[i]
            if inside:
                next.append(label[k - 1] + 1)
                every_walk(next, reset, moves + 1, most, ends, level)


def clocks() raises:
    """Both clocks against every walk of at most 7 steps."""
    var most = 7
    for level in range(1, 4):
        var ends = Dict[String, Int]()
        every_walk(List[Int](), False, 0, most, ends, level)
        var counts = clocked_counts(level, most + 1)
        for entry in ends.items():
            var x = List[Int]()
            for part in entry.key.split():
                x.append(atol(part))
            var t = x.pop()
            assert_equal(counts[1][t][counts[0].index(x)], entry.value)
        var reached = 0
        for t in range(most + 1):
            for n in counts[1][t]:
                reached += 1 if n else 0
        assert_equal(reached, len(ends))

        var reset = Dict[String, Int]()
        every_walk(List[Int](), True, 0, most, reset, level)
        for entry in reset.items():
            var x = List[Int]()
            for part in entry.key.split():
                x.append(atol(part))
            # a label all of whose walks fit in the bound
            # entry j can have been as large as x_j plus the moves made since
            var length = 0
            for j in reversed(range(len(x))):
                length += x[j] + length
            if length <= most:
                assert_equal(reset_count(x), entry.value)


def deep() raises:
    """Deep inside, where x_i >= x_(i+1) + 2 x_(i+2) + ... + 2^(k-i-1) x_k, the reset count is the
    product of b_j^(x_j)."""
    assert_equal(deep_bases(5), [1, 3, 11, 123, 15131])
    var labels: List[List[Int]] = [[4, 3], [3, 3], [10, 4, 3], [7, 3, 2], [12, 4, 2, 1]]
    for x in labels:
        var bases = deep_bases(len(x))
        var product = 1
        for j in range(len(x)):
            for _ in range(x[j]):
                product *= bases[j]
        assert_equal(reset_count(x), product)
    # one short of the bound, one walk meets a wall
    assert_equal(reset_count([9, 4, 3]), 81 * 1331 - 1)


def motzkin() raises:
    """Returns on L_1 are the Motzkin numbers."""
    var shares = returns(1, 6, 8)
    var expected: List[Int] = [1, 1, 2, 4, 9, 21, 51]
    var scale = 1.0
    for n in range(7):
        assert_true(abs(shares[n] * scale - Float64(expected[n])) < 1e-9)
        scale *= 3


def main() raises:
    built()
    clocks()
    deep()
    motzkin()
    print("walk counts: built graphs, every walk, deep labels, Motzkin: ok")
