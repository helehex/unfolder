"""A drawing with straight arrows: every vertex keeps its height, some are
pinned to a middle column, and the others are moved between slots either side of
it for few arrows through shapes, few crossings and short arrows (simulated
annealing). Given ranks, each row also stays in their order.
"""

from std.random import seed, random_float64, random_si64
from std.math import exp, log

comptime SLOT = 60.0
"""Between the places a free vertex can take in a row."""
comptime CLEAR = 40.0
"""The first place is this much further from the middle than one slot."""
comptime REACH = 24.0
"""An arrow this near the centre of a shape runs through it."""


struct Pinned(Movable):
    var x: List[Float64]
    var y: List[Float64]
    var from_: List[Int]
    var to: List[Int]
    var weight: List[Float64]
    """How much a crossing or a hit of each arrow counts."""
    var fixed: List[Bool]
    var rank: List[Int]
    """Vertices of one row stay left to right by rank; empty leaves them free."""

    def __init__(
        out self, y: List[Float64], edges: List[Int], weight: List[Float64],
        pinned: List[Int], rank: List[Int] = List[Int](),
    ):
        """`y` holds the height of each vertex, `edges` pairs of vertices."""
        var n = len(y)
        var fixed = List[Bool](length=n, fill=False)
        for v in pinned:
            fixed[v] = True
        # free vertices fill each row from the middle out, a side at a time
        var x = List[Float64](length=n, fill=0.0)
        for i in range(n):
            if fixed[i]:
                continue
            var before = 0
            var row = 0
            for j in range(n):
                if not fixed[j] and y[j] == y[i]:
                    row += 1
                    before += Int(rank[j] < rank[i] if len(rank) else j < i)
            if len(rank):
                # left to right by rank, about the middle
                var slot = before - row // 2
                x[i] = _place(slot if slot < 0 else slot + 1)
            else:
                x[i] = _place(before // 2 + 1 if before % 2 == 0 else -(before // 2 + 1))
        var from_ = List[Int]()
        var to = List[Int]()
        for k in range(len(edges) // 2):
            from_.append(edges[2 * k])
            to.append(edges[2 * k + 1])
        self.x = x^
        self.y = y.copy()
        self.from_ = from_^
        self.to = to^
        self.weight = weight.copy()
        self.fixed = fixed^
        self.rank = rank.copy()

    def arrange(mut self, moves: Int):
        """Tries `moves` moves of a vertex to another slot of its row, taking the
        place of whatever is there; a worse drawing is kept less often as it goes
        on. Ends on the best drawing seen."""
        seed(1)
        var n = len(self.x)
        var slots = 0
        var touching = List[List[Int]]()
        for i in range(n):
            touching.append(List[Int]())
            var row = 0
            for j in range(n):
                row += Int(self.y[j] == self.y[i])
            slots = max(slots, row // 2 + 4)
        for e in range(len(self.from_)):
            touching[self.from_[e]].append(e)
            touching[self.to[e]].append(e)
        var cost = 0.0
        var least = 0.0
        var best = self.x.copy()
        var hot = 20.0
        var cold = 0.05
        for step in range(moves):
            var v = Int(random_si64(0, Int64(n - 1)))
            if self.fixed[v]:
                continue
            var side = 1 if random_float64() < 0.5 else -1
            var place = _place(side * Int(random_si64(1, Int64(slots))))
            if place == self.x[v]:
                continue
            var other = -1
            for j in range(n):
                if j != v and self.y[j] == self.y[v] and self.x[j] == place:
                    other = j
            if len(self.rank) and (other >= 0 or not self._in_order(v, place)):
                continue
            var moved = touching[v].copy()
            if other >= 0:
                for e in touching[other]:
                    if e not in moved:
                        moved.append(e)
            var before = self._cost(moved, v, other)
            var old = self.x[v]
            self.x[v] = place
            if other >= 0:
                self.x[other] = old
            var change = self._cost(moved, v, other) - before
            var heat = hot * exp(Float64(step) / Float64(moves) * log(cold / hot))
            if change <= 0 or random_float64() < exp(-change / heat):
                cost += change
                if cost < least:
                    least = cost
                    best = self.x.copy()
            else:
                self.x[v] = old
                if other >= 0:
                    self.x[other] = place
        self.x = best^

    def _in_order(self, v: Int, place: Float64) -> Bool:
        """Whether v at `place` keeps its row in the order of the ranks."""
        for j in range(len(self.x)):
            if j != v and self.y[j] == self.y[v] and (self.rank[j] < self.rank[v]) != (self.x[j] < place):
                return False
        return True

    def _cost(self, moved: List[Int], v: Int, w: Int) -> Float64:
        """The part of the cost that a move of v (and w) can change: everything
        about the arrows in `moved`, and other arrows running through v or w."""
        var out = 0.0
        var seen = List[Bool](length=len(self.from_), fill=False)
        for e in moved:
            seen[e] = True
        for e in moved:
            var a = self.from_[e]
            var b = self.to[e]
            out += abs(self.x[a] - self.x[b]) * 0.004 * self.weight[e]
            for f in range(len(self.from_)):
                if (not seen[f] or f > e) and self._cross(e, f):
                    out += max(self.weight[e], self.weight[f])
            for u in range(len(self.x)):
                if self._hit(e, u):
                    out += 6 * self.weight[e]
        for f in range(len(self.from_)):
            if not seen[f]:
                if self._hit(f, v):
                    out += 6 * self.weight[f]
                if w >= 0 and self._hit(f, w):
                    out += 6 * self.weight[f]
        return out

    def _cross(self, e: Int, f: Int) -> Bool:
        var a = self.from_[e]
        var b = self.to[e]
        var c = self.from_[f]
        var d = self.to[f]
        if a == c or a == d or b == c or b == d:
            return False
        return self._turn(a, b, c) * self._turn(a, b, d) < 0 and self._turn(c, d, a) * self._turn(c, d, b) < 0

    def _turn(self, a: Int, b: Int, c: Int) -> Float64:
        """Which side of the line a b the vertex c is on."""
        return (self.x[b] - self.x[a]) * (self.y[c] - self.y[a]) - (self.y[b] - self.y[a]) * (self.x[c] - self.x[a])

    def _hit(self, e: Int, u: Int) -> Bool:
        """Whether arrow e runs through the shape at u, not one of its ends."""
        var a = self.from_[e]
        var b = self.to[e]
        if u == a or u == b:
            return False
        var dx = self.x[b] - self.x[a]
        var dy = self.y[b] - self.y[a]
        var px = self.x[u] - self.x[a]
        var py = self.y[u] - self.y[a]
        var long = dx * dx + dy * dy
        if long == 0:
            return False
        var t = (px * dx + py * dy) / long
        if t <= 0 or t >= 1:
            return False
        var off = px * dy - py * dx
        return off * off < REACH * REACH * long


def _place(slot: Int) -> Float64:
    """The x of a slot: 1, 2 ... to the right of the middle, -1, -2 ... left."""
    return SLOT * Float64(slot) + (CLEAR if slot > 0 else -CLEAR)
