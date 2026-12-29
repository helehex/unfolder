"""Every way of stepping back (docs/walks/higher-order.md, section 2). From research/:

    mojo run -I mojo -I experiments experiments/step_back.mojo

A walk starts at the origin of G, may step up into U(G) and down again, and
repeats no node of either. D(v) is now the set of times at which such a walk
stands on v in G. Each variant is a rule of its own: V(G) has the edges
ud - w(d+1) for d in D(u) and w = u or a neighbour of u.
"""

from unfolding.repeats import unfold, Adj


comptime BUDGET = 20_000_000
comptime ANY = 0  # the upper level may be walked up and down
comptime RISING = 1  # the depth up there never falls, over all visits
comptime CLOCK = 2  # one may stand on (v, d) only at time d


struct Tower(Movable):
    var below: Int
    var adj: Adj
    var join: Adj
    """For a lower node the upper ones it can step to, and back."""
    var depth: List[Int]
    var rule: Int
    var cost: Int
    var used: List[Bool]
    var seen: List[List[Bool]]
    var steps: Int

    def __init__(out self, g: Adj, copy_only: Bool, cost: Int, rule: Int) raises:
        var up = unfold(g, 0, 1)
        var n = len(g)
        self.below = n
        self.rule = rule
        self.cost = cost
        self.adj = g.copy()
        self.depth = List[Int](length=n, fill=-1)
        for row in up.graph:
            var shifted = List[Int]()
            for w in row:
                shifted.append(w + n)
            self.adj.append(shifted^)
        for d in up.depth:
            self.depth.append(d)
        self.join = Adj()
        for _ in range(len(self.adj)):
            self.join.append(List[Int]())
        var first = List[Bool](length=n, fill=True)
        # nodes of U are numbered by depth, so the first over v is its copy
        for i in range(len(up.vertex)):
            var v = up.vertex[i]
            if copy_only and not first[v]:
                continue
            first[v] = False
            self.join[v].append(n + i)
            self.join[n + i].append(v)
        self.used = List[Bool](length=len(self.adj), fill=False)
        self.seen = List[List[Bool]]()
        for _ in range(n):
            self.seen.append(List[Bool]())
        self.steps = 0

    def visit(mut self, x: Int, t: Int, high: Int):
        """At x after t steps; `high` is the greatest depth stood on above."""
        if self.steps >= BUDGET:
            return
        self.steps += 1
        self.used[x] = True
        if x < self.below:
            while len(self.seen[x]) <= t:
                self.seen[x].append(False)
            self.seen[x][t] = True
        for i in range(len(self.adj[x])):
            var y = self.adj[x][i]
            if not self.used[y] and self.allowed(y, t + 1, high):
                self.visit(y, t + 1, max(high, self.depth[y]))
        for i in range(len(self.join[x])):
            var y = self.join[x][i]
            if not self.used[y] and self.allowed(y, t + self.cost, high):
                self.visit(y, t + self.cost, max(high, self.depth[y]))
        self.used[x] = False

    def allowed(self, y: Int, t: Int, high: Int) -> Bool:
        if y < self.below or self.rule == ANY:
            return True
        if self.rule == RISING:
            return self.depth[y] >= high
        return self.depth[y] == t


def next_graph(g: Adj, seen: List[List[Bool]]) -> Adj:
    var n = len(g)
    var deepest = 0
    for row in seen:
        deepest = max(deepest, len(row))
    var index = List[Int](length=(deepest + 1) * n, fill=-1)
    var count = 0
    var h = Adj()

    for u in range(n):
        for d in range(len(seen[u])):
            if not seen[u][d]:
                continue
            var near = g[u].copy()
            near.append(u)
            for w in near:
                var ends: List[Int] = [d * n + u, (d + 1) * n + w]
                for i in range(2):
                    if index[ends[i]] < 0:
                        index[ends[i]] = count
                        count += 1
                        h.append(List[Int]())
                h[index[ends[0]]].append(index[ends[1]])
                h[index[ends[1]]].append(index[ends[0]])
    # the origin first: it is the root of the next step
    var origin = index[0]
    if origin > 0:
        for i in range(len(h)):
            for k in range(len(h[i])):
                if h[i][k] == origin:
                    h[i][k] = 0
                elif h[i][k] == 0:
                    h[i][k] = origin
        h.swap_elements(0, origin)
    return h^


def history(copy_only: Bool, cost: Int, rule: Int) raises -> String:
    var g: Adj = [List[Int]()]
    var line = String("1")
    for _ in range(2, 7):
        var tower = Tower(g, copy_only, cost, rule)
        tower.visit(0, 0, 0)
        var cut = tower.steps >= BUDGET
        g = next_graph(g, tower.seen)
        line += String(", ", "≥ " if cut else "", len(g))
        if cut or len(g) > 70:
            break
    return line


def main() raises:
    var rules: List[String] = ["any depth", "depth never falls", "depth is the time"]
    for rule in range(3):
        for cost in [1, 0]:
            for copy_only in [True, False]:
                print(
                    rules[rule], ", step between levels costs ", cost, ", join ",
                    "copy" if copy_only else "all nodes", ": ", history(copy_only, cost, rule), sep="",
                )

    # depth is the time and the step costs 1: the walk never comes back down,
    # so D is that of G alone, vertex by vertex (docs/walks/higher-order.md)
    var g: Adj = [List[Int]()]
    for k in range(1, 6):
        for copy_only in [True, False]:
            var tower = Tower(g, copy_only, 1, CLOCK)
            var alone = Tower(g, copy_only, 1, CLOCK)
            for i in range(len(alone.join)):
                alone.join[i] = List[Int]()
            tower.visit(0, 0, 0)
            alone.visit(0, 0, 0)
            for v in range(len(g)):
                if tower.seen[v] != alone.seen[v]:
                    raise Error("a walk came back down")
        var tower = Tower(g, False, 1, CLOCK)
        tower.visit(0, 0, 0)
        g = next_graph(g, tower.seen)
        print("same D with and without the upper level on G", k, sep="")
