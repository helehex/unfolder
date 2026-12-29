"""Checks the lattice squaring of docs/growth/growth-constant.md.

Given L(M, H), an entry node z and a target node v on the path q, the proof
writes down a path from z to v whose length can be tuned. This program builds
those paths, checks that each is a self-avoiding path of the lattice, and
compares their lengths with the bounds the note states.

    mojo run -I mojo mojo/check_squaring.mojo
"""

from std.random import random_ui64, seed


struct Walk(Movable):
    """A walk in L(M, H), recorded node by node."""

    var x: List[Int]
    var y: List[Int]

    def __init__(out self, x: Int, y: Int):
        self.x = [x]
        self.y = [y]

    def to(mut self, x: Int, y: Int) raises:
        var dx = x - self.x[len(self.x) - 1]
        var dy = y - self.y[len(self.y) - 1]
        if abs(dx) != 1 or abs(dy) != 1:
            raise Error("not an edge")
        self.x.append(x)
        self.y.append(y)

    def row(mut self, x: Int, low: Int) raises:
        """Zigzag sideways to column x inside the rows low, low + 1."""
        while self.x[len(self.x) - 1] != x:
            var here = self.x[len(self.x) - 1]
            var next = 2 * low + 1 - self.y[len(self.y) - 1]
            self.to(here + (1 if x > here else -1), next)

    def column(mut self, y: Int, low: Int) raises:
        """Zigzag up or down to row y inside the columns low, low + 1."""
        while self.y[len(self.y) - 1] != y:
            var here = self.y[len(self.y) - 1]
            var next = 2 * low + 1 - self.x[len(self.x) - 1]
            self.to(next, here + (1 if y > here else -1))

    def tooth(mut self, c: Int, base: Int, depth: Int) raises:
        """From (c, base) to (c + 4, base), dipping depth + 1 rows."""
        self.column(base - depth, c)
        var x = self.x[len(self.x) - 1]
        self.to(x + 1, base - depth - 1)
        self.to(x + 2, base - depth)
        self.column(base, c + 2)
        self.row(c + 4, base)

    def length(self) -> Int:
        return len(self.x) - 1


def check_path(w: Walk, M: Int, H: Int, mut seen: List[Int], stamp: Int) raises:
    for i in range(len(w.x)):
        var x = w.x[i]
        var y = w.y[i]
        if x < 0 or x > M or y < 0 or y > H or (x + y) % 2 != 0:
            raise Error("leaves the lattice at " + String(x) + "," + String(y))
        var k = y * (M + 1) + x
        if seen[k] == stamp:
            raise Error("repeats " + String(x) + "," + String(y))
        seen[k] = stamp


def free_blocks(M: Int) -> Int:
    return M // 4 - 7


def depth(H: Int) -> Int:
    return H - 7


def spend(M: Int, H: Int, s: Int, w: Int, t: Int, u: Int, teeth: Int) raises -> Walk:
    """The path from z = (s, w) to v = (t, u). Each of the F free blocks gets a
    tooth of the same depth, `teeth`. Needs s >= M/2 and w <= H/2."""
    var base = H - 4
    var end = M - 4
    var side = s - 1 if s == M else s + 1
    var walk = Walk(s, w)
    if w > 0:
        walk.column(1, min(s, side))
    walk.row(1, 0)
    walk.column(base, 0)
    walk.row(4, base)
    var a = (t - 4) // 4 * 4
    var b = (t + 7) // 4 * 4
    var left = free_blocks(M)
    var c = 4
    while c < end:
        if c == a:
            # Under v, to leave column t free from above.
            walk.column(u - 3, a)
            walk.to(walk.x[walk.length()] + 1, u - 4)
            walk.row(b - 2, u - 4)
            walk.column(base, b - 2)
            walk.row(b, base)
            c = b
            continue
        var near = c <= s + 1 and c + 4 >= s - 1
        if not near and left > 0:
            walk.tooth(c, base, teeth)
            left -= 1
        else:
            walk.tooth(c, base, 0)
        c += 4
    if left != 0:
        raise Error("too few free blocks")
    walk.column(H, end)
    walk.row(t, H - 1)
    walk.column(u, t - 1)
    return walk^


def target(M: Int, H: Int, s: Int) raises -> Walk:
    """The path q: a meander with full teeth, high and flat near column s."""
    var base = H - 10
    var walk = Walk(8, base)
    var c = 8
    while c < M - 12:
        var near = c <= s + 12 and c + 4 >= s - 12
        walk.tooth(c, base, 0 if near else base - 7)
        c += 4
    return walk^


def bounds(M: Int, H: Int) -> Tuple[Int, Int]:
    """(M', H') as the note states them: q has at least M' edges, and every node
    of q has every length of its parity in a common window of height H'."""
    return ((M - 52) * (H - 17) // 2, 2 * free_blocks(M) * depth(H) - M - 3 * H - 16)


def check_case(M: Int, H: Int, s: Int, w: Int, every: Int) raises -> Int:
    """All v on q (every `every`-th) for one entry node. Returns how many."""
    var seen = List[Int](length=(M + 1) * (H + 1), fill=0)
    var stamp = 1
    var q = target(M, H, s)
    check_path(q, M, H, seen, stamp)
    if q.length() < bounds(M, H)[0]:
        raise Error("q is too short")
    var least_top = 1 << 60
    var most_bottom = 0
    var checked = 0
    var i = 0
    while i <= q.length():
        var t = q.x[i]
        var u = q.y[i]
        var low = spend(M, H, s, w, t, u, 0)
        var high = spend(M, H, s, w, t, u, depth(H))
        stamp += 1
        check_path(low, M, H, seen, stamp)
        stamp += 1
        check_path(high, M, H, seen, stamp)
        if high.length() - low.length() != 2 * free_blocks(M) * depth(H):
            raise Error("the teeth do not add their depth")
        if low.x[len(low.x) - 1] != t or low.y[len(low.y) - 1] != u:
            raise Error("ends at the wrong node")
        most_bottom = max(most_bottom, low.length())
        least_top = min(least_top, high.length())
        checked += 1
        i += every
    # Every node of q has all lengths of its parity in most_bottom .. least_top.
    var height = least_top - most_bottom - 1
    if height < bounds(M, H)[1]:
        raise Error("the window is too narrow: " + String(height))
    return checked


def main() raises:
    seed(1)
    var sizes: List[Int] = [64, 32, 80, 40, 100, 64, 128, 64]
    for n in range(len(sizes) // 2):
        var M = sizes[2 * n]
        var H = sizes[2 * n + 1]
        var total = 0
        var entries = 0
        # Every entry node, up to the two reflections.
        for s in range(M // 2, M + 1):
            for w in range(H // 2 + 1):
                if (s + w) % 2 == 0:
                    total += check_case(M, H, s, w, 1 if n < 2 else 7)
                    entries += 1
        print("L(", M, ",", H, "):", entries, "entries,", total, "targets, all good")
    var M = 488
    var H = 460
    var total = 0
    for _ in range(40):
        var s = M // 2 + Int(random_ui64(0, UInt64(M // 2)))
        var w = Int(random_ui64(0, UInt64(H // 2)))
        w += (s + w) % 2
        total += check_case(M, H, s, w, 211)
    print("L(", M, ",", H, "): 40 random entries,", total, "targets, all good")
    print("stated bounds there: M' >=", bounds(M, H)[0], " H' >=", bounds(M, H)[1])
