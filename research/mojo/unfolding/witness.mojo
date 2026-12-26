"""Witness search: path lengths found as explicit paths, in graphs too large to
enumerate. Everything recorded is exact (the path was walked); anything not
recorded is unknown, never absent.

The moves keep one self-avoiding path from the root and change it:

* extend or rotate (Posa): join the end to a neighbour; if that neighbour is
  already on the path, reverse the piece after it, which gives a new end;
* detour: replace a short stretch by another route through unused vertices
  that is at least as long;
* cut: drop a piece of the tail.
"""

from .graph import Graph
from .lengths import LengthSets


struct Rng(Movable):
    """xorshift64."""

    var state: UInt64

    def __init__(out self, seed: Int):
        self.state = UInt64(seed) * 0x9E3779B97F4A7C15 + 1

    @always_inline
    def below(mut self, n: Int) -> Int:
        self.state ^= self.state << 13
        self.state ^= self.state >> 7
        self.state ^= self.state << 17
        return Int((self.state >> 11) % UInt64(n))


struct Search(Movable):
    var g: Graph
    var rng: Rng
    var path: List[Int]
    var pos: List[Int]
    """Index of each vertex on the path, or -1."""
    var found: LengthSets
    var best: List[Int]
    """The longest path seen."""
    var ends: List[List[Int]]
    """For each vertex, the longest path seen that ends there."""
    var mark: List[Int]
    var stamp: Int

    def __init__(out self, var g: Graph, r: Int, seed: Int):
        var n = g.size()
        self.g = g^
        self.rng = Rng(seed)
        self.path = [r]
        self.pos = List[Int](length=n, fill=-1)
        self.pos[r] = 0
        self.found = LengthSets(n)
        self.found.add(r, 0)
        self.best = [r]
        self.ends = List[List[Int]](length=n, fill=List[Int]())
        self.ends[r] = [r]
        self.mark = List[Int](length=n, fill=0)
        self.stamp = 0

    def record(mut self, start: Int):
        """Every prefix of the path is a path: note positions from `start` on."""
        for k in range(start, len(self.path)):
            var v = self.path[k]
            self.found.add(v, k)
            if k >= len(self.ends[v]):
                self.ends[v].clear()
                for i in range(k + 1):
                    self.ends[v].append(self.path[i])
        if len(self.path) > len(self.best):
            self.best = self.path.copy()

    def load(mut self, seed: List[Int], keep: Int) raises:
        """Restart from the first `keep` vertices of a path, checking it."""
        for v in self.path:
            self.pos[v] = -1
        self.path.clear()
        for k in range(keep):
            var v = seed[k]
            if self.pos[v] >= 0 or (k == 0 and v != self.best[0]):
                raise Error("not a self-avoiding path from the root")
            if k > 0 and not self.g.has_edge(seed[k - 1], v):
                raise Error("not an edge of the graph")
            self.pos[v] = k
            self.path.append(v)
        self.record(0)

    def _rotate(mut self):
        var length = len(self.path)
        var end = self.path[length - 1]
        var w = self.g.adj[end][self.rng.below(len(self.g.adj[end]))]
        var i = self.pos[w]
        if i < 0:
            self.pos[w] = length
            self.path.append(w)
            self.record(length)
        elif i < length - 2:
            var x = i + 1
            var y = length - 1
            while x < y:
                var a = self.path[x]
                var b = self.path[y]
                self.path[x] = b
                self.path[y] = a
                self.pos[b] = x
                self.pos[a] = y
                x += 1
                y -= 1
            self.record(i + 1)

    def _route(mut self, a: Int, b: Int, budget: Int, mut out: List[Int]) -> Bool:
        """A random depth-first route a -> b whose interior is unused."""
        self.stamp += 1
        var stack: List[Int] = [a]
        var tried: List[Int] = [0]
        var steps = 0
        var shift = self.rng.below(1 << 20)
        while stack and steps < budget:
            steps += 1
            var v = stack[len(stack) - 1]
            var k = tried[len(tried) - 1]
            var degree = len(self.g.adj[v])
            if k >= degree:
                _ = stack.pop()
                _ = tried.pop()
                continue
            tried[len(tried) - 1] = k + 1
            var w = self.g.adj[v][(k + shift + v * 13) % degree]
            if w == b and len(stack) > 1:
                if self.rng.below(4) != 0 or k + 1 >= degree:
                    out.clear()
                    for i in range(1, len(stack)):
                        out.append(stack[i])
                    return True
                continue
            if self.pos[w] >= 0 or self.mark[w] == self.stamp:
                continue
            self.mark[w] = self.stamp
            stack.append(w)
            tried.append(0)
        return False

    def _detour(mut self, span: Int, budget: Int, shorten: Bool, mut route: List[Int]):
        var length = len(self.path)
        if length < 2:
            return
        var i = self.rng.below(length - 1)
        var j = min(length - 1, i + 1 + self.rng.below(1 + self.rng.below(span)))
        for k in range(i + 1, j):
            self.pos[self.path[k]] = -1
        var ok = self._route(self.path[i], self.path[j], budget, route)
        if ok and (shorten or len(route) + 1 >= j - i):
            var tail = List[Int](capacity=length - j)
            for k in range(j, length):
                tail.append(self.path[k])
            self.path.shrink(i + 1)
            for v in route:
                self.pos[v] = len(self.path)
                self.path.append(v)
            for v in tail:
                self.pos[v] = len(self.path)
                self.path.append(v)
            self.record(i + 1)
        else:
            for k in range(i + 1, j):
                self.pos[self.path[k]] = k

    def run(mut self, iterations: Int, span: Int, budget: Int, cuts: Bool = True):
        """Random moves. Without `cuts` the path never gets shorter."""
        var route = List[Int]()
        for _ in range(iterations):
            var kind = self.rng.below(64)
            if kind < 24:
                self._rotate()
            elif kind < 60:
                self._detour(span, budget, False, route)
            elif cuts and kind < 63:
                self._detour(span, budget, True, route)
            elif cuts and self.rng.below(8) == 0:
                var cut = 1 + self.rng.below(1 + self.rng.below(40))
                for _ in range(min(cut, len(self.path) - 1)):
                    self.pos[self.path.pop()] = -1

    def hold(mut self, v: Int, lowest: Int, iterations: Int) raises:
        """Keep the far end at v and vary the length: detours never move the ends.
        Starting from the longest path to v, mostly shorten while the path is
        longer than `lowest`, the smallest length still wanted."""
        var seed = self.ends[v].copy()
        if len(seed) < 3:
            return
        self.load(seed, len(seed))
        var route = List[Int]()
        for _ in range(iterations):
            var shorten = len(self.path) - 1 > lowest and self.rng.below(4) == 0
            self._detour(2 + self.rng.below(30), 120, shorten, route)

    def walk(mut self, root: Int, dist: List[Int], steps: Int, bias: Int):
        """A randomised depth-first search from the root, which reaches the
        short lengths the long paths skip. bias 1: fewest free neighbours
        first; 2: far from the root first."""
        self.restart(root)
        var left = steps
        self._walk(dist, left, bias)

    def _walk(mut self, dist: List[Int], mut left: Int, bias: Int):
        var v = self.path[len(self.path) - 1]
        if left <= 0:
            return
        left -= 1
        var next = List[Int]()
        var keys = List[Int]()
        for w in self.g.adj[v]:
            if self.pos[w] >= 0:
                continue
            var key = self.rng.below(1024)
            if bias == 1:
                for x in self.g.adj[w]:
                    key += 1024 if self.pos[x] < 0 else 0
            elif bias == 2:
                key += 1024 * (self.g.size() - dist[w])
            next.append(w)
            keys.append(key)
        while next and left > 0:
            var b = 0
            for i in range(1, len(next)):
                if keys[i] < keys[b]:
                    b = i
            var w = next.pop(b)
            _ = keys.pop(b)
            self.pos[w] = len(self.path)
            self.path.append(w)
            self.record(len(self.path) - 1)
            self._walk(dist, left, bias if self.rng.below(16) else 0)
            self.pos[self.path.pop()] = -1

    def restart(mut self, root: Int):
        for v in self.path:
            self.pos[v] = -1
        self.path = [root]
        self.pos[root] = 0

    def _reachable(mut self, a: Int, b: Int) -> Int:
        """Distance from a to b through unused vertices, or -1."""
        self.stamp += 1
        self.mark[a] = self.stamp
        var queue: List[Int] = [a]
        var head = 0
        var depth = 0
        while head < len(queue):
            var end = len(queue)
            while head < end:
                var u = queue[head]
                head += 1
                if u == b:
                    return depth
                for w in self.g.adj[u]:
                    if self.mark[w] != self.stamp and self.pos[w] < 0:
                        self.mark[w] = self.stamp
                        queue.append(w)
            depth += 1
        return -1

    def aim(mut self, root: Int, target: Int, length: Int, steps: Int) -> Bool:
        """Look for a path of exactly this length to the target."""
        self.restart(root)
        var left = steps
        return self._aim(target, length, left)

    def _aim(mut self, target: Int, length: Int, mut left: Int) -> Bool:
        var v = self.path[len(self.path) - 1]
        var d = len(self.path) - 1
        if v == target:
            return d == length
        if d >= length or left <= 0:
            return False
        left -= 1
        var next = List[Int]()
        for w in self.g.adj[v]:
            if self.pos[w] < 0:
                next.append(w)
        while next and left > 0:
            var w = next.pop(self.rng.below(len(next)))
            var k = self._reachable(w, target)
            if k < 0 or d + 1 + k > length:
                continue
            self.pos[w] = len(self.path)
            self.path.append(w)
            self.record(len(self.path) - 1)
            var ok = self._aim(target, length, left)
            self.pos[self.path.pop()] = -1
            if ok:
                return True
        return False
