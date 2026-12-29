"""Walks of the total unfolding, counted exactly and drawn uniformly at random.

A walk on a graph G from x (lazy.mojo) follows a path of G, may repeat once, and
jumps from a node of H = U(G, x) to carry on along H from there. So with W(G, x, n)
the ways to make n more moves, and P(y, l) the paths and repeats of l steps
recorded at node y of H,

    W(G, x, n) = sum of P(y, n) + sum over l < n of P(y, l) W(H, y, n - 1 - l).

W(H, y, m) only needs H within m steps of y, a small graph, and equal small
graphs are counted once.
"""

from std.random import random_ui64


struct Ball(Copyable, Movable):
    """A graph cut off at some depth below its root, node 0."""

    var adj: List[List[Int]]
    var depth: List[Int]
    var vertex: List[Int]
    """The node of the graph before that each node lies over."""

    def __init__(out self):
        """G_1: one vertex."""
        self.adj = [List[Int]()]
        self.depth = [0]
        self.vertex = [0]


def _paths(g: Ball, v: Int, d: Int, most: Int, mut used: List[Bool], mut at: List[Int], repeats: Bool):
    at[d * len(used) + v] += 1
    if d == most:
        return
    if repeats:
        at[(d + 1) * len(used) + v] += 1  # a stay
    for w in g.adj[v]:
        if not used[w]:
            used[w] = True
            _paths(g, w, d + 1, most, used, at, repeats)
            used[w] = False
        elif repeats:
            at[(d + 1) * len(used) + w] += 1


def path_counts(g: Ball, r: Int, most: Int, repeats: Bool = False) -> List[Int]:
    """`result[d * size + v]`: the paths of d <= most steps from r to v, and with
    `repeats` the walks that repeat at their last step as well."""
    var n = len(g.adj)
    var at = List[Int](length=(most + 1) * n, fill=0)
    var used = List[Bool](length=n, fill=False)
    used[r] = True
    _paths(g, r, 0, most, used, at, repeats)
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


def about(g: Ball, r: Int, most: Int) -> Ball:
    """g within `most` steps of r, which becomes node 0; `vertex` says which node
    of g each one is."""
    var out = Ball()
    out.vertex[0] = r
    var found = List[Int](length=len(g.adj), fill=-1)
    found[r] = 0
    var i = 0
    while i < len(out.vertex):
        if out.depth[i] < most:
            for w in g.adj[out.vertex[i]]:
                if found[w] < 0:
                    found[w] = len(out.vertex)
                    out.vertex.append(w)
                    out.depth.append(out.depth[i] + 1)
                    out.adj.append(List[Int]())
        i += 1
    for a in range(len(out.vertex)):
        for w in g.adj[out.vertex[a]]:
            if found[w] >= 0:
                out.adj[a].append(found[w])
    return out^


struct Counter(Movable):
    """W(g, root, n), remembered for every small graph met."""

    var memo: Dict[String, Int]

    def __init__(out self):
        self.memo = Dict[String, Int]()

    def count(mut self, g: Ball, n: Int) raises -> Int:
        """Ways to make n moves on g from its root, g reaching n - 1 steps."""
        if n == 0:
            return 1
        if n == 1:
            return len(g.adj[0]) + 2
        var key = String(n)
        for a in range(len(g.adj)):
            key += ";"
            for b in g.adj[a]:
                if b > a:
                    key += String(b, ",")
        if key in self.memo:
            return self.memo[key]
        var size = len(g.adj)
        var at = path_counts(g, 0, n, True)
        var up = unfold_ball(g, 0, n - 1)
        var total = 0
        for x in range(size):
            total += at[n * size + x]
        for y in range(len(up.adj)):
            var l = up.depth[y]
            var ways = at[l * size + up.vertex[y]]
            if ways:
                total += ways * self.count(about(up, y, n - 1 - l), n - 1 - l)
        self.memo[key] = total
        return total


struct _Graph(Movable):
    """The graph G a walk is running along from its node 0, and U(G, 0)."""

    var ball: Ball
    var label: List[List[Int]]
    var up: Ball
    var node: Dict[Int, Int]
    """depth * size + vertex -> node of `up`."""
    var jump: Dict[Int, Int]
    """node of `up` * 256 + moves left after jumping from it -> ways."""

    def __init__(out self, var ball: Ball, var label: List[List[Int]], left: Int):
        """With `left` moves to go."""
        self.up = unfold_ball(ball, 0, max(0, left - 1))
        self.node = Dict[Int, Int]()
        for y in range(len(self.up.adj)):
            self.node[self.up.depth[y] * len(ball.adj) + self.up.vertex[y]] = y
        self.ball = ball^
        self.label = label^
        self.jump = Dict[Int, Int]()

    def at(self, v: Int, d: Int) raises -> Int:
        return self.node[d * len(self.ball.adj) + v]

    def after_jump(mut self, mut c: Counter, y: Int, m: Int) raises -> Int:
        var key = y * 256 + m
        if key not in self.jump:
            self.jump[key] = c.count(about(self.up, y, m), m)
        return self.jump[key]

    def walks(
        mut self, mut c: Counter, v: Int, d: Int, left: Int, mut used: List[Bool],
    ) raises -> Int:
        """Ways to finish from v after d steps, with `left` moves to go."""
        if left == 0:
            return 1
        var total = self.after_jump(c, self.at(v, d), left - 1)
        var next = self.ball.adj[v].copy()
        next.append(v)
        for w in next:
            if not used[w]:
                used[w] = True
                total += self.walks(c, w, d + 1, left - 1, used)
                used[w] = False
            elif left == 1:
                total += 1
            else:
                total += self.after_jump(c, self.at(w, d + 1), left - 2)
        return total


def sample_walk(mut c: Counter, steps: Int) raises -> List[List[Int]]:
    """The node after each number of moves of one walk, every walk of `steps`
    moves equally likely."""
    var labels: List[List[Int]] = [List[Int]()]
    if steps == 0:
        return labels^
    # the first move is the jump onto G_1
    var g = _Graph(Ball(), [List[Int]()], steps - 1)
    var time = 1
    labels.append([time])
    var v = 0
    var d = 0
    var used: List[Bool] = [True]
    var repeated = False
    while time < steps:
        var left = steps - time
        var jumps = repeated
        var to = v
        if not repeated:
            var pick = Int(random_ui64(0, UInt64(g.walks(c, v, d, left, used) - 1)))
            var early = g.after_jump(c, g.at(v, d), left - 1)
            jumps = pick < early
            if not jumps:
                pick -= early
                var next = g.ball.adj[v].copy()
                next.append(v)
                for w in next:
                    var ways: Int
                    if not used[w]:
                        used[w] = True
                        ways = g.walks(c, w, d + 1, left - 1, used)
                        used[w] = False
                    else:
                        ways = 1 if left == 1 else g.after_jump(c, g.at(w, d + 1), left - 2)
                    if pick < ways:
                        to = w
                        break
                    pick -= ways
        time += 1
        if jumps:
            var ball = about(g.up, g.at(v, d), left - 1)
            var label = List[List[Int]]()
            for x in ball.vertex:
                var word = g.label[g.up.vertex[x]].copy()
                word.append(time - 1 - d + g.up.depth[x])
                label.append(word^)
            used = List[Bool](length=len(ball.adj), fill=False)
            used[0] = True
            g = _Graph(ball^, label^, left - 1)
            v = 0
            d = 0
            repeated = False
        else:
            repeated = used[to]
            used[to] = True
            v = to
            d += 1
        var word = g.label[v].copy()
        word.append(time)
        labels.append(word^)
    return labels^
