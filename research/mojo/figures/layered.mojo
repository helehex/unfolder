"""A layered drawing (Sugiyama's method): each vertex keeps its row, and x is
chosen for few crossings and short arrows, around some pinned vertices that stay
in the middle. An arrow over several rows gets a bend in each row between, so
that it goes round the shapes there.
"""

from std.random import seed, random_float64

comptime FAR = 1.0e18
"""Further than any x."""


def _lists(n: Int) -> List[List[Int]]:
    var out = List[List[Int]]()
    for _ in range(n):
        out.append(List[Int]())
    return out^


def _chains(
    mut row: List[Int], mut half: List[Float64], edges: List[Int], bend: Float64,
) -> List[List[Int]]:
    """The chain of each edge (pairs in `edges`): its ends, and between them a
    new bend for each row passed, added to `row` and `half`."""
    var out = List[List[Int]]()
    for k in range(len(edges) // 2):
        var a = edges[2 * k]
        var b = edges[2 * k + 1]
        var chain: List[Int] = [a]
        var step = 1 if row[b] > row[a] else -1
        for n in range(1, abs(row[b] - row[a])):
            chain.append(len(row))
            row.append(row[a] + step * n)
            half.append(bend)
        chain.append(b)
        out.append(chain^)
    return out^


struct Layout(Movable):
    var x: List[Float64]
    """Of each vertex, then of each bend. The pinned ones are about 0."""
    var row: List[Int]
    var chains: List[List[Int]]
    """For each edge: its vertices and bends, from its start to its end."""
    var half: List[Float64]
    var pinned: List[Bool]
    var near: List[List[Int]]
    """The neighbours of each vertex or bend, along the chains."""
    var rows: List[List[Int]]
    var vertices: Int

    def __init__(
        out self, row: List[Int], half: List[Float64], edges: List[Int],
        pinned: List[Int], gap: Float64, bend: Float64,
    ):
        """`edges` holds pairs; `pinned` the pinned vertices, those of one row in
        the order to set them left to right; `gap` the space between shapes and
        `bend` the half width kept free for a passing arrow."""
        # built in locals and moved in whole at the end
        var of_row = row.copy()
        var halves = List[Float64]()
        for h in half:
            halves.append(h + gap / 2)
        var chains = _chains(of_row, halves, edges, bend)
        var n = len(of_row)
        var near = _lists(n)
        for c in range(len(chains)):
            for k in range(len(chains[c]) - 1):
                var a = chains[c][k]
                var b = chains[c][k + 1]
                near[a].append(b)
                near[b].append(a)
        var last = 0
        for r in of_row:
            last = max(last, r)
        var rows = _lists(last + 1)
        for i in range(n):
            rows[of_row[i]].append(i)
        var x = List[Float64](length=n, fill=0.0)
        var fixed = List[Bool](length=n, fill=False)
        for r in range(last + 1):
            var here = List[Int]()
            for v in pinned:
                if of_row[v] == r:
                    here.append(v)
            var width = 0.0
            for v in here:
                width += 2 * halves[v]
            var at = -width / 2
            for v in here:
                fixed[v] = True
                x[v] = at + halves[v]
                at += 2 * halves[v]
        self.vertices = len(row)
        self.x = x^
        self.row = of_row^
        self.chains = chains^
        self.half = halves^
        self.pinned = fixed^
        self.near = near^
        self.rows = rows^

    def arrange(mut self, restarts: Int, sweeps: Int):
        """The best of several random starts, each swept down and up."""
        var best = List[Float64]()
        var least = FAR
        for start in range(restarts):
            seed(start)
            for i in range(len(self.x)):
                if not self.pinned[i]:
                    self.x[i] = random_float64(-600.0, 600.0)
            for sweep in range(sweeps):
                for k in range(len(self.rows)):
                    self._settle(k if sweep % 2 == 0 else len(self.rows) - 1 - k)
                if sweep % 4 == 3:
                    self._transpose()
            for k in range(len(self.rows)):
                self._settle(k)
            var cost = self._cost()
            if cost < least:
                least = cost
                best = self.x.copy()
        self.x = best^

    def _wanted(self, i: Int) -> Float64:
        """The mean of the neighbours, bends pulling each other harder so that
        long arrows run straight."""
        var sum = 0.0
        var weight = 0.0
        for j in self.near[i]:
            var w = 4.0 if i >= self.vertices and j >= self.vertices else 1.0
            sum += w * self.x[j]
            weight += w
        return sum / weight if weight > 0 else self.x[i]

    def _settle(mut self, r: Int):
        """Puts a row's free vertices as near as they fit to where they want to
        be, on the side of the pinned ones they lean to."""
        var low = 0.0
        var high = 0.0
        var any = False
        for i in self.rows[r]:
            if self.pinned[i]:
                var l = self.x[i] - self.half[i]
                var h = self.x[i] + self.half[i]
                low = min(low, l) if any else l
                high = max(high, h) if any else h
                any = True
        var want = List[Float64](length=len(self.x), fill=0.0)
        var order = List[Int]()
        for i in self.rows[r]:
            if not self.pinned[i]:
                want[i] = self._wanted(i)
                # insertion sort: rows are short
                var k = len(order)
                order.append(i)
                while k and want[order[k - 1]] > want[i]:
                    order[k] = order[k - 1]
                    k -= 1
                order[k] = i
        if not any:
            self._fit(order, want, -FAR, FAR)
            return
        var left = List[Int]()
        var right = List[Int]()
        for i in order:
            if want[i] < (low + high) / 2:
                left.append(i)
            else:
                right.append(i)
        self._fit(left, want, -FAR, low)
        self._fit(right, want, high, FAR)

    def _fit(mut self, order: List[Int], want: List[Float64], low: Float64, high: Float64):
        """The x nearest to `want` (least squares) that keep the order, the
        widths and the bounds: isotonic regression by pooling neighbours."""
        if len(order) == 0:
            return
        var offset = List[Float64]()
        var at = 0.0
        for k in range(len(order)):
            if k:
                at += self.half[order[k - 1]] + self.half[order[k]]
            offset.append(at)
        var sums = List[Float64]()
        var counts = List[Int]()
        for k in range(len(order)):
            sums.append(want[order[k]] - offset[k])
            counts.append(1)
            while len(sums) > 1 and sums[len(sums) - 2] * Float64(counts[len(sums) - 1]) >= sums[len(sums) - 1] * Float64(counts[len(sums) - 2]):
                var s = sums.pop()
                var c = counts.pop()
                sums[len(sums) - 1] += s
                counts[len(counts) - 1] += c
        var bottom = low + self.half[order[0]]
        var top = high - self.half[order[len(order) - 1]] - at
        var k = 0
        for block in range(len(sums)):
            var value = max(bottom, min(top, sums[block] / Float64(counts[block])))
            for _ in range(counts[block]):
                self.x[order[k]] = value + offset[k]
                k += 1

    def _crossed(self, a: Int, b: Int) -> Int:
        """Crossings between the arrows of a and of b, of one row, a left of b."""
        var out = 0
        for p in self.near[a]:
            for q in self.near[b]:
                out += Int(self.row[p] == self.row[q] and self.x[p] > self.x[q])
        return out

    def _transpose(mut self):
        """Swaps neighbours in a row where that uncrosses arrows."""
        for row in self.rows:
            for a in row:
                for b in row:
                    if self.pinned[a] or self.pinned[b] or self.x[a] >= self.x[b]:
                        continue
                    var touching = self.x[b] - self.x[a] <= self.half[a] + self.half[b] + 1
                    if touching and self._crossed(b, a) < self._crossed(a, b):
                        var left = self.x[a] - self.half[a]
                        var right = self.x[b] + self.half[b]
                        self.x[b] = left + self.half[b]
                        self.x[a] = right - self.half[a]

    def _cost(self) -> Float64:
        """Crossings first, then how far the arrows run sideways."""
        var between = List[List[Int]](length=len(self.rows), fill=List[Int]())
        var length = 0.0
        for chain in self.chains:
            for k in range(len(chain) - 1):
                var a = chain[k]
                var b = chain[k + 1]
                length += abs(self.x[a] - self.x[b])
                if self.row[a] > self.row[b]:
                    a, b = b, a
                between[self.row[a]].append(a)
                between[self.row[a]].append(b)
        var crossings = 0
        for segments in between:
            for i in range(len(segments) // 2):
                for j in range(i):
                    var top = self.x[segments[2 * i]] - self.x[segments[2 * j]]
                    var end = self.x[segments[2 * i + 1]] - self.x[segments[2 * j + 1]]
                    crossings += Int(top * end < 0)
        return 1000.0 * Float64(crossings) + length / 10
