"""Maximum flow and minimum cuts in an undirected graph with real capacities
(Dinic), and the Gomory-Hu cut tree (Gusfield's method)."""

comptime EPS = 1.0e-9


struct Network(Movable):
    var n: Int
    var to: List[Int]
    var capacity: List[Float64]
    var residual: List[Float64]
    var out: List[List[Int]]

    def __init__(out self, n: Int):
        self.n = n
        self.to = List[Int]()
        self.capacity = List[Float64]()
        self.residual = List[Float64]()
        self.out = List[List[Int]](length=n, fill=List[Int]())

    def add_edge(mut self, a: Int, b: Int, capacity: Float64):
        """Arcs 2k and 2k + 1 are the two directions of one edge."""
        self.out[a].append(len(self.to))
        self.to.append(b)
        self.capacity.append(capacity)
        self.out[b].append(len(self.to))
        self.to.append(a)
        self.capacity.append(capacity)

    def _levels(self, s: Int) -> List[Int]:
        var level = List[Int](length=self.n, fill=-1)
        level[s] = 0
        var queue: List[Int] = [s]
        var head = 0
        while head < len(queue):
            var u = queue[head]
            head += 1
            for a in self.out[u]:
                var v = self.to[a]
                if level[v] < 0 and self.residual[a] > EPS:
                    level[v] = level[u] + 1
                    queue.append(v)
        return level^

    def _push(mut self, u: Int, t: Int, limit: Float64, level: List[Int], mut next: List[Int]) -> Float64:
        if u == t:
            return limit
        while next[u] < len(self.out[u]):
            var a = self.out[u][next[u]]
            var v = self.to[a]
            if level[v] == level[u] + 1 and self.residual[a] > EPS:
                var got = self._push(v, t, min(limit, self.residual[a]), level, next)
                if got > EPS:
                    self.residual[a] -= got
                    self.residual[a ^ 1] += got
                    return got
            next[u] += 1
        return 0.0

    def max_flow(mut self, s: Int, t: Int) -> Float64:
        self.residual = self.capacity.copy()
        var total = 0.0
        while True:
            var level = self._levels(s)
            if level[t] < 0:
                return total
            var next = List[Int](length=self.n, fill=0)
            while True:
                var got = self._push(s, t, 1.0e18, level, next)
                if got <= EPS:
                    break
                total += got

    def source_side(self, s: Int) -> List[Bool]:
        """After max_flow: the smallest source side of a minimum cut."""
        var level = self._levels(s)
        var side = List[Bool](length=self.n, fill=False)
        for v in range(self.n):
            side[v] = level[v] >= 0
        return side^

    def sink_side(self, t: Int) -> List[Bool]:
        """After max_flow: the smallest sink side of a minimum cut."""
        var side = List[Bool](length=self.n, fill=False)
        side[t] = True
        var queue: List[Int] = [t]
        var head = 0
        while head < len(queue):
            var u = queue[head]
            head += 1
            for a in self.out[u]:
                var v = self.to[a]
                if not side[v] and self.residual[a ^ 1] > EPS:
                    side[v] = True
                    queue.append(v)
        return side^


def cut_tree(mut net: Network, part: List[Int], mut parent: List[Int], mut weight: List[Float64]):
    """The Gomory-Hu tree of one connected component `part`: the edges are
    (part[i], parent of part[i]) for i > 0, and removing one leaves the two
    sides of a minimum cut between its ends, of that edge's weight."""
    var root = part[0]
    for v in part:
        parent[v] = root
    parent[root] = -1
    for k in range(1, len(part)):
        var s = part[k]
        var t = parent[s]
        var value = net.max_flow(s, t)
        var side = net.source_side(s)
        weight[s] = value
        for v in part:
            if v != s and side[v] and parent[v] == t:
                parent[v] = s
        if parent[t] >= 0 and side[parent[t]]:
            parent[s] = parent[t]
            parent[t] = s
            weight[s] = weight[t]
            weight[t] = value
