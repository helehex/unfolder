"""Higher-order rules (docs/walks/higher-order.md). From research/:

    mojo run experiments/higher.mojo

A graph is a set of depth words ("0.1.2") with edges. Every search has a budget
of walk steps; a row that hits it is marked and holds lower bounds only.
"""

comptime BUDGET = 50_000_000
comptime Adj = List[List[Int]]

# Walk rules.
comptime PATH = 0  # repeated vertex
comptime COLUMN = 1  # also: once a walk leaves a column it does not come back
comptime ARC = 2  # repeated directed edge
comptime EDGE = 3  # repeated edge


struct Graph(Copyable, Movable):
    var names: List[String]
    var index: Dict[String, Int]
    var adj: Adj

    def __init__(out self):
        self.names = List[String]()
        self.index = Dict[String, Int]()
        self.adj = Adj()

    def node(mut self, name: String) raises -> Int:
        if name not in self.index:
            self.index[name] = len(self.names)
            self.names.append(name)
            self.adj.append(List[Int]())
        return self.index[name]

    def join(mut self, a: Int, b: Int):
        if b not in self.adj[a]:
            self.adj[a].append(b)
            self.adj[b].append(a)

    def edges(self) -> Int:
        var total = 0
        for row in self.adj:
            total += len(row)
        return total // 2


def point() raises -> Graph:
    var g = Graph()
    _ = g.node("0")
    return g^


def dot(name: String) -> Int:
    """Where the last letter starts, after its dot. 0 for the word "0"."""
    var at = 0
    var bytes = name.as_bytes()
    for i in range(len(bytes)):
        if bytes[i] == Byte(46):
            at = i
    return at


def column(name: String) -> String:
    """The name without its last letter."""
    return String(name[byte=0:dot(name)])


def depth(name: String) raises -> Int:
    var at = dot(name)
    return Int(String(name[byte=at + 1 if at > 0 else 0:]))


struct Search(Movable):
    var rule: Int
    var home: List[Int]
    """COLUMN: the column of each vertex, as a number."""
    var used: List[Bool]
    """Vertices, or directed edges u n + w."""
    var left: List[Bool]
    var seen: List[List[Bool]]
    """Entry seen[v][d]: a walk of d steps that may go on ends at v."""
    var extends_to: Dict[Int, Bool]
    """Keys (u n + w) n2 + d: such a walk at u goes on to w and may still go on."""
    var steps: Int

    def __init__(out self, g: Graph, rule: Int) raises:
        var n = len(g.names)
        self.rule = rule
        var columns = Dict[String, Int]()
        self.home = List[Int]()
        for name in g.names:
            var c = column(name)
            if c not in columns:
                columns[c] = len(columns)
            self.home.append(columns[c])
        self.used = List[Bool](length=n * n if rule >= ARC else n, fill=False)
        self.left = List[Bool](length=n, fill=False)
        self.seen = List[List[Bool]]()
        for _ in range(n):
            self.seen.append(List[Bool]())
        self.extends_to = Dict[Int, Bool]()
        self.steps = 0

    def visit(mut self, g: Graph, u: Int, d: Int):
        """The walk has d steps and ends at u."""
        if self.steps >= BUDGET:
            return
        self.steps += 1
        while len(self.seen[u]) <= d:
            self.seen[u].append(False)
        self.seen[u][d] = True
        var n = len(g.names)
        for i in range(len(g.adj[u]) + 1):
            var w = u if i == len(g.adj[u]) else g.adj[u][i]  # the last is a stay
            if self.rule >= ARC:
                var arc = u * n + w
                var back = w * n + u
                if self.rule == EDGE:
                    arc = min(u, w) * n + max(u, w)
                    back = arc
                if self.used[arc]:
                    continue
                self.used[arc] = True
                self.extends_to[(u * n + w) * 1_000_000 + d] = True
                self.visit(g, w, d + 1)
                self.used[arc] = False
            else:
                if self.used[w]:
                    continue
                var leaves = self.rule == COLUMN and self.home[w] != self.home[u]
                if leaves and self.left[self.home[w]]:
                    continue
                var before = self.left[self.home[u]]
                if leaves:
                    self.left[self.home[u]] = True
                self.used[w] = True
                self.extends_to[(u * n + w) * 1_000_000 + d] = True
                self.visit(g, w, d + 1)
                self.used[w] = False
                if leaves:
                    self.left[self.home[u]] = before

    def walk(mut self, g: Graph, r: Int):
        if self.rule < ARC:
            self.used[r] = True
        self.visit(g, r, 0)


def unfold(g: Graph, r: Int, rule: Int, repeat: Bool, mut out: Graph) raises -> Int:
    """Adds U(g, r) to `out` and returns the walk steps used. With `repeat` a
    walk may end on its first repeat (the current rule). Without it only the
    walks that may go on count."""
    var s = Search(g, rule)
    s.walk(g, r)
    var n = len(g.names)
    _ = out.node(g.names[r] + ".0")
    for u in range(n):
        for d in range(len(s.seen[u])):
            if not s.seen[u][d]:
                continue
            for i in range(len(g.adj[u]) + 1):
                var w = u if i == len(g.adj[u]) else g.adj[u][i]
                if repeat or ((u * n + w) * 1_000_000 + d) in s.extends_to:
                    var a = out.node(g.names[u] + "." + String(d))
                    var b = out.node(g.names[w] + "." + String(d + 1))
                    out.join(a, b)
    return s.steps


def history(rule: Int, repeat: Bool, label: String) raises:
    """Sizes along the always-origin history."""
    var g = point()
    var line = label + ": 1"
    for _ in range(2, 9):
        var next = Graph()
        var steps = unfold(g, 0, rule, repeat, next)
        var cut = steps >= BUDGET
        line += ", " + String(len(next.names)) + (" (cut off)" if cut else "")
        if cut or len(next.names) == len(g.names) or len(next.names) > 400:
            break
        g = next^
    print(line)


# ------------------------------------------------------- merged over histories


def key(g: Graph) raises -> String:
    var pairs = List[String]()
    for a in range(len(g.names)):
        for b in g.adj[a]:
            if g.names[a] < g.names[b]:
                pairs.append(g.names[a] + "-" + g.names[b])
    sort(pairs)
    var out = String("")
    for p in pairs:
        out += p + " "
    return out


def merge(mut into: Graph, g: Graph) raises:
    for name in g.names:
        _ = into.node(name)
    for a in range(len(g.names)):
        for b in g.adj[a]:
            into.join(into.node(g.names[a]), into.node(g.names[b]))


def holes(g: Graph) raises -> Int:
    """Depths missing inside the columns."""
    var low = Dict[String, Int]()
    var high = Dict[String, Int]()
    var count = Dict[String, Int]()
    for name in g.names:
        var c = column(name)
        var d = depth(name)
        low[c] = min(low.get(c, d), d)
        high[c] = max(high.get(c, d), d)
        count[c] = count.get(c, 0) + 1
    var total = 0
    for item in count.items():
        total += high[item.key] - low[item.key] + 1 - item.value
    return total


def unions() raises:
    print("union over all histories (H) against the single graphs")
    var level: List[Graph] = [point()]
    var accumulate = point()
    for k in range(2, 6):
        # the last level walks H, and many roots there reach the budget
        var found = Dict[String, Bool]()
        var next = List[Graph]()
        var merged = Graph()
        var most_nodes = 0
        var most_edges = 0
        for g in level:
            for r in range(len(g.names)):
                var u = Graph()
                _ = unfold(g, r, PATH, True, u)
                var name = key(u)
                if name in found:
                    continue
                found[name] = True
                most_nodes = max(most_nodes, len(u.names))
                most_edges = max(most_edges, u.edges())
                merge(merged, u)
                next.append(u^)
        # walking the merged itself, about every root
        var walked = Graph()
        var cut = 0
        for r in range(len(accumulate.names)):
            if unfold(accumulate, r, PATH, True, walked) >= BUDGET:
                cut += 1
        var inside = True
        for name in merged.names:
            if name not in walked.index:
                inside = False
        for a in range(len(merged.names)):
            for b in merged.adj[a]:
                var x = merged.names[a]
                var y = merged.names[b]
                if x not in walked.index or y not in walked.index or walked.index[y] not in walked.adj[walked.index[x]]:
                    inside = False
        # edges the step rule allows: depths one apart, columns equal or joined
        var possible = 0
        for a in range(len(merged.names)):
            for b in range(len(merged.names)):
                if depth(merged.names[b]) != depth(merged.names[a]) + 1:
                    continue
                var x = column(merged.names[a])
                var y = column(merged.names[b])
                if x == y or accumulate.index[y] in accumulate.adj[accumulate.index[x]]:
                    possible += 1
        print("  k=", k, ": H has ", merged.edges(), " of ", possible, " edges its columns allow", sep="")
        print(
            "  k=", k, ": ", len(next), " graphs, largest ", most_nodes, " nodes ", most_edges,
            " edges; H has ", len(merged.names), " nodes ", merged.edges(), " edges, ", holes(merged),
            " holes in columns; walking H gives ", len(walked.names), " nodes ", walked.edges(),
            " edges, contains H: ", inside, ", roots cut off: ", cut, sep="",
        )
        level = next^
        accumulate = merged^


# ----------------------------------------------- union on the causal clock


@fieldwise_init
struct Timed(Copyable, Movable):
    var graph: Graph
    var times: List[String]
    """Each node's name with every letter replaced by its clock tick."""
    var clock: Int
    """c of the graph: a node of depth d is built at tick d + c."""


def clocked() raises:
    """c_1 = 0 and c_{k+1} = c_k + (depth of the root) + 1 (docs/rule/causal.md).
    `all`: every letter of a name is shifted. `last`: only the newest depth."""
    print("union with depths shifted to clock ticks")
    var level: List[Timed] = [Timed(point(), ["0"], 0)]
    var all_before = point()
    var last_before = point()
    for k in range(2, 6):
        var found = Dict[String, Bool]()
        var next = List[Timed]()
        var all = Graph()
        var last = Graph()
        for h in level:
            for r in range(len(h.graph.names)):
                var u = Graph()
                _ = unfold(h.graph, r, PATH, True, u)
                var clock = h.clock + depth(h.graph.names[r]) + 1
                var times = List[String]()
                var tails = List[String]()
                for name in u.names:
                    var parent = h.graph.index[column(name)]
                    var tick = String(depth(name) + clock)
                    times.append(h.times[parent] + "." + tick)
                    tails.append(column(name) + "." + tick)
                for a in range(len(u.names)):
                    for b in u.adj[a]:
                        all.join(all.node(times[a]), all.node(times[b]))
                        last.join(last.node(tails[a]), last.node(tails[b]))
                var name = key(u) + String(clock)
                if name not in found:
                    found[name] = True
                    next.append(Timed(u^, times^, clock))
        report(k, "all", all, all_before)
        # columns of `last` are the unshifted words of the previous union
        var unshifted = Graph()
        for h in next:
            merge(unshifted, h.graph)
        report(k, "last", last, last_before)
        level = next^
        all_before = all^
        last_before = unshifted^


def report(k: Int, label: String, merged: Graph, before: Graph) raises:
    var possible = 0
    for a in range(len(merged.names)):
        for b in range(len(merged.names)):
            if depth(merged.names[b]) != depth(merged.names[a]) + 1:
                continue
            var x = column(merged.names[a])
            var y = column(merged.names[b])
            if x == y or before.index[y] in before.adj[before.index[x]]:
                possible += 1
    print(
        "  k=", k, " shift ", label, ": ", len(merged.names), " nodes, ", merged.edges(), " of ",
        possible, " edges, ", holes(merged), " holes", sep="",
    )


# ------------------------------------------------------- walks that go back


def towers(copy_edges: Bool) raises:
    """G_k and G_{k+1} joined, the walk starting at the origin of G_k. The join
    is a step like any other, and no node of the tower may repeat."""
    print("walks that go back, joined by", "the copy" if copy_edges else "the projection")
    var g = point()
    for k in range(1, 5):
        var up = Graph()
        _ = unfold(g, 0, PATH, True, up)
        var tower = g.copy()
        var shift = len(g.names)
        for name in up.names:
            _ = tower.node(name)
        for a in range(len(up.names)):
            for b in up.adj[a]:
                tower.join(shift + a, shift + b)
        var first = List[Bool](length=shift, fill=True)
        var order = List[Int]()
        for i in range(len(up.names)):
            order.append(i)  # numbered by the search, so find the least depth
        for v in range(shift):
            var least = -1
            var best = -1
            for i in range(len(up.names)):
                if column(up.names[i]) == g.names[v]:
                    var d = depth(up.names[i])
                    if not copy_edges:
                        tower.join(v, shift + i)
                    if least < 0 or d < least:
                        least = d
                        best = i
            if copy_edges:
                tower.join(v, shift + best)
        var alone = Search(g, PATH)
        alone.walk(g, 0)
        var back = Search(tower, PATH)
        back.walk(tower, 0)
        var pairs_alone = 0
        var pairs_back = 0
        var long_alone = 0
        var long_back = 0
        for v in range(shift):
            for d in range(len(alone.seen[v])):
                if alone.seen[v][d]:
                    pairs_alone += 1
                    long_alone = max(long_alone, d)
            for d in range(len(back.seen[v])):
                if back.seen[v][d]:
                    pairs_back += 1
                    long_back = max(long_back, d)
        print(
            "  G", k, " with G", k + 1, ": (vertex, length) pairs on G", k, " ", pairs_alone, " -> ",
            pairs_back, ", longest ", long_alone, " -> ", long_back,
            "  (cut off)" if back.steps >= BUDGET else "", sep="",
        )
        g = up^


def main() raises:
    clocked()
    unions()
    towers(True)
    towers(False)
    print("sizes along the always-origin history")
    history(PATH, True, "vertex, may end on a repeat (current)")
    history(PATH, False, "vertex, no repeats")
    history(EDGE, True, "edge, may end on a repeat")
    history(EDGE, False, "edge, no repeats")
    history(ARC, True, "directed edge, may end on a repeat")
    history(ARC, False, "directed edge, no repeats")
    history(COLUMN, True, "vertex, never back to a column")
