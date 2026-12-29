"""Merge counts on the unfolding lattice with no stopping rule (docs/rule/lattice.md).

With no walk ever stopped, U(G, r) is every walk from r merged by (end, length),
so the number of walks into a node is one application of the closed
neighbourhood operator P = I + A after another:

    M(v, d) = sum of M(w, d - 1) over w equal or next to v.

A `Region` is the part of L_k inside a box, with P on it.
"""

comptime ORTHANT = 0
"""Entries at least 0: every history's graphs together, clock reset."""
comptime CHAMBER = 1
"""0 <= x_1 <= ... <= x_k: the always-origin history, or no reset."""


def lattice_steps(k: Int) -> List[List[Int]]:
    """The closed neighbourhood of 0 in L_k: the stay, then every word that is 0
    on a prefix and +1 or -1 on all the rest. 2^(k+1) - 1 of them."""
    var steps = List[List[Int]]()
    steps.append(List[Int](length=k, fill=0))
    for prefix in range(k):
        for signs in range(1 << (k - prefix)):
            var step = List[Int](length=k, fill=0)
            for i in range(prefix, k):
                step[i] = 1 if (signs >> (i - prefix)) & 1 else -1
            steps.append(step^)
    return steps^


struct Region(Movable):
    """The points of L_k with entries below `side`, inside one of the walls,
    with their closed neighbourhoods. Point 0 is the origin."""

    var points: List[List[Int]]
    var start: List[Int]
    """`near[start[i] : start[i + 1]]` is the closed neighbourhood of point i."""
    var near: List[Int]
    var cell: List[Int]
    """The point of each cell of the box, or -1 outside the walls."""
    var side: Int

    def __init__(out self, k: Int, side: Int, walls: Int):
        var cells = 1
        for _ in range(k):
            cells *= side
        var cell = List[Int](length=cells, fill=-1)
        var points = List[List[Int]]()
        for c in range(cells):
            var word = List[Int]()
            var rest = c
            for _ in range(k):
                word.append(rest % side)
                rest //= side
            var inside = True
            if walls == CHAMBER:
                for i in range(1, k):
                    inside = inside and word[i - 1] <= word[i]
            if inside:
                cell[c] = len(points)
                points.append(word^)
        var steps = lattice_steps(k)
        var start: List[Int] = [0]
        var near = List[Int]()
        for p in points:
            for step in steps:
                var c = 0
                var place = 1
                var inside = True
                for i in range(k):
                    var x = p[i] + step[i]
                    inside = inside and 0 <= x and x < side
                    c += place * x
                    place *= side
                if inside and cell[c] >= 0:
                    near.append(cell[c])
            start.append(len(near))
        self.points = points^
        self.start = start^
        self.near = near^
        self.cell = cell^
        self.side = side

    def size(self) -> Int:
        return len(self.points)

    def index(self, word: List[Int]) -> Int:
        """The point with these entries, or -1."""
        var c = 0
        var place = 1
        for x in word:
            if x < 0 or x >= self.side:
                return -1
            c += place * x
            place *= self.side
        return self.cell[c]

    def spread[type: DType](self, values: List[Scalar[type]], mut out: List[Scalar[type]]):
        """out = P values."""
        for i in range(self.size()):
            var sum = Scalar[type](0)
            for j in range(self.start[i], self.start[i + 1]):
                sum += values[self.near[j]]
            out[i] = sum


def deep_bases(k: Int) -> List[Int]:
    """b_1 = 1, b_(j+1) = b_j^2 + 2: deep inside, the merge count of the reset
    lattice at x is the product of b_j^(x_j)."""
    var bases: List[Int] = [1]
    for _ in range(1, k):
        var b = bases[len(bases) - 1]
        bases.append(b * b + 2)
    return bases^


def reset_count(x: List[Int]) -> Int:
    """The walks of the total unfolding, with no stopping rule, that end at the
    label x of the reset clock: depths, any length. M(x, d) = P^d M at x, and
    M of the empty label is 1. Exact while it fits an Int."""
    var k = len(x)
    if k <= 1:
        return 1
    var depth = x[k - 1]
    var here = List[Int]()
    for i in range(k - 1):
        here.append(x[i])
    if depth == 0:
        return reset_count(here)
    var total = 0
    for step in lattice_steps(k - 1):
        var back = List[Int]()
        var inside = True
        for i in range(k - 1):
            back.append(here[i] + step[i])
            inside = inside and back[i] >= 0
        if inside:
            back.append(depth - 1)
            total += reset_count(back)
    return total


def clocked_counts(k: Int, times: Int) -> Tuple[Region, List[List[Int]]]:
    """The walks into each label of length k of the total unfolding with jumps
    free and no reset, so that the last entry of a label is its time, below
    `times`. Returns the positions (the first k - 1 entries) and counts[t][i].

    A label is entered by the jump made at its own position and time, or by a
    step from a neighbour one time earlier:
        N_k(v, t) = [t = last(v)] N_(k-1)(v) + sum N_k(w, t - 1) over w in N[v].
    """
    var region = Region(k - 1, times, CHAMBER)
    var counts = List[List[Int]]()
    var jumps = List[List[Int]]()  # N_(k-1), by time then position
    var shorter = Region(max(k - 2, 0), times, CHAMBER)
    if k > 1:
        var below = clocked_counts(k - 1, times)
        jumps = below[1].copy()
    for t in range(times):
        var now = List[Int](length=region.size(), fill=0)
        if t > 0:
            region.spread(counts[t - 1], now)
        for i in range(region.size()):
            ref v = region.points[i]
            var entered = v[k - 2] if k > 1 else 0
            if t < entered:
                now[i] = 0
            elif t == entered:
                if k == 1:
                    now[i] = 1
                else:
                    var head = List[Int]()
                    for j in range(k - 2):
                        head.append(v[j])
                    now[i] += jumps[entered][shorter.index(head)]
        counts.append(now^)
    return (region^, counts^)


def returns(k: Int, moves: Int, side: Int) -> List[Float64]:
    """The walks of n = 0 .. moves moves on the chamber of L_k from the origin
    back to it, each divided by (2^(k+1) - 1)^n. This is the merge count of the
    node (origin, n) of G_(k+2) on the always-origin history. Entries are cut at
    `side`, which only matters for walks that go that far."""
    var region = Region(k, side, CHAMBER)
    var share = 1.0 / Float64((1 << (k + 1)) - 1)
    var now = List[Float64](length=region.size(), fill=0.0)
    var next = now.copy()
    now[0] = 1.0
    var out: List[Float64] = [1.0]
    for _ in range(moves):
        region.spread(now, next)
        for i in range(len(next)):
            next[i] *= share
        swap(now, next)
        out.append(now[0])
    return out^
