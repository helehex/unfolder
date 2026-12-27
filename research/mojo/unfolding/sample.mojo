"""Walks of the total unfolding, counted exactly and drawn uniformly at random.

A walk of n steps runs along a graph without repeating a node, or jumps from the
node x where it stands to the root of U(G, x). So with C(G, n) the walks of n
steps from the root of G, and P(x, l) the paths of l steps from the root to x,

    C(G, n) = sum of P(x, n)  +  sum over l < n of P(x, l) C(U(G, x), n - 1 - l).

C(U(G, x), m) only needs U(G, x) down to depth m, a small graph, and equal small
graphs are counted once.
"""

from std.random import random_ui64


struct Ball(Copyable, Movable):
    """A graph cut off at some depth below its root, node 0."""

    var adj: List[List[Int]]
    var depth: List[Int]
    var vertex: List[Int]
    """The node of the graph below that each node lies over."""

    def __init__(out self):
        """G_1: one vertex."""
        self.adj = [List[Int]()]
        self.depth = [0]
        self.vertex = [0]


def _paths(g: Ball, v: Int, d: Int, most: Int, mut used: List[Bool], mut at: List[Int]):
    at[d * len(used) + v] += 1
    if d == most:
        return
    for w in g.adj[v]:
        if not used[w]:
            used[w] = True
            _paths(g, w, d + 1, most, used, at)
            used[w] = False


def path_counts(g: Ball, r: Int, most: Int) -> List[Int]:
    """`result[d * size + v]`: the paths of d <= most steps from r to v."""
    var n = len(g.adj)
    var at = List[Int](length=(most + 1) * n, fill=0)
    var used = List[Bool](length=n, fill=False)
    used[r] = True
    _paths(g, r, 0, most, used, at)
    return at^


def unfold_ball(g: Ball, r: Int, most: Int) -> Ball:
    """U(G, r) down to depth `most`. G must reach `most` - 1 steps from r."""
    var out = Ball()
    if most == 0:
        out.vertex[0] = r
        return out^
    var n = len(g.adj)
    var at = path_counts(g, r, most - 1)
    var index = List[Int](length=(most + 1) * n, fill=-1)
    var present = List[Bool](length=(most + 1) * n, fill=False)
    present[r] = True
    for d in range(most):
        for u in range(n):
            if at[d * n + u]:
                present[(d + 1) * n + u] = True
                for w in g.adj[u]:
                    present[(d + 1) * n + w] = True
    out.adj = List[List[Int]]()
    out.depth = List[Int]()
    out.vertex = List[Int]()
    for d in range(most + 1):
        for v in range(n):
            if present[d * n + v]:
                index[d * n + v] = len(out.vertex)
                out.vertex.append(v)
                out.depth.append(d)
                out.adj.append(List[Int]())
    for d in range(most):
        for u in range(n):
            if at[d * n + u]:
                var a = index[d * n + u]
                var b = index[(d + 1) * n + u]
                out.adj[a].append(b)
                out.adj[b].append(a)
                for w in g.adj[u]:
                    var c = index[(d + 1) * n + w]
                    out.adj[a].append(c)
                    out.adj[c].append(a)
    return out^


struct Counter(Movable):
    """C(G, n), remembered for every small graph met."""

    var memo: Dict[String, Int]

    def __init__(out self):
        self.memo = Dict[String, Int]()

    def count(mut self, g: Ball, n: Int) raises -> Int:
        """Walks of n steps from the root of g, which reaches depth n."""
        if n == 0:
            return 1
        if n == 1:
            return len(g.adj[0]) + 1
        if n == 2:
            var total = len(g.adj[0]) + 2
            for w in g.adj[0]:
                total += len(g.adj[w])
            return total
        var key = String(n)
        for a in range(len(g.adj)):
            key += ";"
            for b in g.adj[a]:
                if b > a:
                    key += String(b, ",")
        if key in self.memo:
            return self.memo[key]
        var size = len(g.adj)
        var at = path_counts(g, 0, n)
        var total = 0
        for x in range(size):
            total += at[n * size + x]
        for l in range(n):
            for x in range(size):
                if at[l * size + x]:
                    total += at[l * size + x] * self.count(unfold_ball(g, x, n - 1 - l), n - 1 - l)
        self.memo[key] = total
        return total


@fieldwise_init
struct Walk(Copyable, Movable):
    var labels: List[List[Int]]
    """The node after each number of steps, as its list of times."""
    var jumps: Int
    var ups: Int
    """Steps that go back in time."""


struct _Graph(Movable):
    """The graph a walk is running along, and what it has found out about it."""

    var ball: Ball
    var label: List[List[Int]]
    var jump: Dict[Int, Int]
    """(node, steps left after the jump) -> walks."""

    def __init__(out self, var ball: Ball, var label: List[List[Int]]):
        self.ball = ball^
        self.label = label^
        self.jump = Dict[Int, Int]()

    def after_jump(mut self, mut c: Counter, x: Int, m: Int) raises -> Int:
        var key = x * 256 + m
        if key not in self.jump:
            self.jump[key] = c.count(unfold_ball(self.ball, x, m), m)
        return self.jump[key]

    def walks(mut self, mut c: Counter, v: Int, left: Int, mut used: List[Bool]) raises -> Int:
        """Ways to finish from v, with `left` steps to go."""
        if left == 0:
            return 1
        var total = self.after_jump(c, v, left - 1)
        var near = self.ball.adj[v].copy()
        for w in near:
            if not used[w]:
                used[w] = True
                total += self.walks(c, w, left - 1, used)
                used[w] = False
        return total


def _time(label: List[Int]) -> Int:
    return label[len(label) - 1] if len(label) else 0


def sample_walk(mut c: Counter, steps: Int) raises -> Walk:
    """One walk of `steps` steps, every such walk equally likely."""
    var labels: List[List[Int]] = [List[Int]()]
    var g = _Graph(Ball(), [List[Int]()])
    var v = 0
    var used: List[Bool] = [True]
    var jumps = 0
    var ups = 0
    for t in range(steps):
        var left = steps - t
        var pick = Int(random_ui64(0, UInt64(g.walks(c, v, left, used) - 1)))
        var up = g.after_jump(c, v, left - 1)
        if pick < up:
            var ball = unfold_ball(g.ball, v, left - 1)
            var start = _time(g.label[v]) + 1
            var label = List[List[Int]]()
            for x in range(len(ball.adj)):
                var word = g.label[ball.vertex[x]].copy()
                word.append(start + ball.depth[x])
                label.append(word^)
            used = List[Bool](length=len(ball.adj), fill=False)
            used[0] = True
            v = 0
            g = _Graph(ball^, label^)
            jumps += 1
        else:
            pick -= up
            var near = g.ball.adj[v].copy()
            for w in near:
                if used[w]:
                    continue
                used[w] = True
                var below = g.walks(c, w, left - 1, used)
                if pick < below:
                    if g.ball.depth[w] < g.ball.depth[v]:
                        ups += 1
                    v = w
                    break
                used[w] = False
                pick -= below
        labels.append(g.label[v].copy())
    return Walk(labels^, jumps, ups)
