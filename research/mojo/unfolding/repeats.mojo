"""Unfolding under any repeat rule, by plain search (docs/memories.md).

A rule says what each step of a walk uses. A walk ends before it would use the
same thing twice, and U(G, r) is the merge of the walks that are left by
(end vertex, length). Only the rule differs between variants: `Search` and
`unfold_under` are generic over it. Independent of the path search in
`unfolding.graph`, so it also serves as a check on it.
"""

comptime Adj = List[List[Int]]
comptime BUDGET = 100_000_000
# `unfold(g, r, memory)`: memory >= 1 is `Runs(memory)`, TRAIL is `Trail()`.
comptime TRAIL = 0


trait Rule(Copyable, Movable, Deinitable):
    def uses(self, g: Adj, walk: List[Int], w: Int, mut out: List[Int]):
        """Appends what adding w to `walk` uses, as numbers of 0 or more."""
        ...

    def name(self) -> String:
        """What stored results of this rule are filed under."""
        ...

    def over(self, g: Adj, h: Adj, vertex: List[Int]) -> Self:
        """The rule on H = U(G, r), given the vertex of G under each node of H."""
        ...


@fieldwise_init
struct Runs(Rule):
    """No run of `length` vertices twice. Length 1 is the unfolder's rule: no
    vertex twice."""

    var length: Int

    def uses(self, g: Adj, walk: List[Int], w: Int, mut out: List[Int]):
        if len(walk) + 1 < self.length:
            return
        var code = 0
        for i in range(len(walk) - self.length + 1, len(walk)):
            code = code * len(g) + walk[i]
        out.append(code * len(g) + w)

    def name(self) -> String:
        return "ur" if self.length == 1 else String("runs", self.length)

    def over(self, g: Adj, h: Adj, vertex: List[Int]) -> Self:
        return self.copy()


@fieldwise_init
struct Trail(Rule):
    """No edge twice, in either direction; a stay is a loop, used once."""

    def uses(self, g: Adj, walk: List[Int], w: Int, mut out: List[Int]):
        if walk:
            var u = walk[len(walk) - 1]
            out.append(min(u, w) * len(g) + max(u, w))

    def name(self) -> String:
        return "trail"

    def over(self, g: Adj, h: Adj, vertex: List[Int]) -> Self:
        return self.copy()


struct Birth(Rule):
    """No two edges born at the same node, in any graph so far. A stay at u is
    born at u; every other edge of U(G, r) is born where the edge of G under it
    was. So a walk is a rainbow walk, with birth nodes as the colours."""

    var classes: Adj
    """`classes[u][i]`: the birth node of the edge from u to its i-th neighbour."""
    var first: Int
    """The number of the node at vertex 0; vertex u's is first + u. Smaller
    numbers are nodes of earlier graphs."""

    def __init__(out self, var classes: Adj = Adj(), first: Int = 0):
        # A single vertex has no edges, so the default is the rule on G_1.
        self.classes = classes^
        self.first = first

    def of(self, g: Adj, u: Int, w: Int) -> Int:
        """The birth node of the step u -> w."""
        if u == w:
            return self.first + u
        for i in range(len(g[u])):
            if g[u][i] == w:
                return self.classes[u][i]
        return -1

    def uses(self, g: Adj, walk: List[Int], w: Int, mut out: List[Int]):
        if walk:
            out.append(self.of(g, walk[len(walk) - 1], w))

    def name(self) -> String:
        return "birth"

    def over(self, g: Adj, h: Adj, vertex: List[Int]) -> Self:
        var classes = Adj()
        for a in range(len(h)):
            var row = List[Int]()
            for b in h[a]:
                row.append(self.of(g, vertex[a], vertex[b]))
            classes.append(row^)
        return Self(classes^, self.first + len(g))

    def count(self) -> Int:
        """The distinct birth nodes on the edges of this graph."""
        var seen = Dict[Int, Bool]()
        for row in self.classes:
            for c in row:
                seen[c] = True
        return len(seen)


struct Both[A: Rule, B: Rule](Rule):
    """A walk may use nothing twice under either rule."""

    var first: Self.A
    var second: Self.B

    def __init__(out self, var first: Self.A, var second: Self.B):
        self.first = first^
        self.second = second^

    def uses(self, g: Adj, walk: List[Int], w: Int, mut out: List[Int]):
        # even and odd numbers keep the two rules' uses apart
        var at = len(out)
        self.first.uses(g, walk, w, out)
        var middle = len(out)
        self.second.uses(g, walk, w, out)
        for i in range(at, len(out)):
            out[i] = 2 * out[i] + (1 if i >= middle else 0)

    def name(self) -> String:
        return self.first.name() + "+" + self.second.name()

    def over(self, g: Adj, h: Adj, vertex: List[Int]) -> Self:
        return Self(self.first.over(g, h, vertex), self.second.over(g, h, vertex))


def stopping_time[R: Rule](g: Adj, walk: List[Int], rule: R) raises -> Int:
    """The first step of `walk` that uses something a second time, or len(walk)
    when none does. `walk` lists vertices; step i arrives at walk[i]."""
    var used = Dict[Int, Bool]()
    var spent = List[Int]()
    var so_far = List[Int]()
    for i in range(len(walk)):
        var mark = len(spent)
        rule.uses(g, so_far, walk[i], spent)
        for j in range(mark, len(spent)):
            if spent[j] in used:
                return i
            used[spent[j]] = True
        so_far.append(walk[i])
    return len(walk)


struct Search[R: Rule](Movable):
    """Every walk the rule admits from one root, keeping only where they end."""

    var rule: Self.R
    var seen: List[List[Bool]]
    """Entry `seen[v]`: by length d, whether an admitted walk of d steps ends at v."""
    var used: Dict[Int, Bool]
    var walk: List[Int]
    var longest: List[Int]
    """The first of the longest admitted walks, as its vertices."""
    var steps: Int
    var spent: List[Int]
    """What the walk has used, in order."""

    def __init__(out self, n: Int, var rule: Self.R):
        self.rule = rule^
        self.seen = List[List[Bool]]()
        for _ in range(n):
            self.seen.append(List[Bool]())
        self.used = Dict[Int, Bool]()
        self.walk = List[Int]()
        self.longest = List[Int]()
        self.steps = 0
        self.spent = List[Int]()

    def visit(mut self, g: Adj, w: Int) raises:
        if self.steps >= BUDGET:
            return
        var mark = len(self.spent)
        self.rule.uses(g, self.walk, w, self.spent)
        for i in range(mark, len(self.spent)):
            var k = self.spent[i]
            if k in self.used and self.used[k]:
                # undo this step's earlier uses
                for j in range(mark, i):
                    self.used[self.spent[j]] = False
                self.spent.shrink(mark)
                return
            self.used[k] = True
        self.steps += 1
        var d = len(self.walk)
        while len(self.seen[w]) <= d:
            self.seen[w].append(False)
        self.seen[w][d] = True
        self.walk.append(w)
        if len(self.walk) > len(self.longest):
            self.longest = self.walk.copy()
        self.visit(g, w)  # a stay
        for x in g[w]:
            self.visit(g, x)
        _ = self.walk.pop()
        for i in range(mark, len(self.spent)):
            self.used[self.spent[i]] = False
        self.spent.shrink(mark)


struct Step(Movable):
    """One unfolding: the graph, the pair (vertex, depth) of each node, the
    longest walk and how many walks were searched."""

    var graph: Adj
    var vertex: List[Int]
    var depth: List[Int]
    var longest: Int
    var steps: Int

    def __init__(out self, var graph: Adj, var vertex: List[Int], var depth: List[Int], longest: Int, steps: Int):
        self.graph = graph^
        self.vertex = vertex^
        self.depth = depth^
        self.longest = longest
        self.steps = steps


def length_sets_under[R: Rule](g: Adj, r: Int, rule: R) raises -> List[List[Bool]]:
    """D(u): `result[u][d]` when an admitted walk of d steps goes r -> u. Read it with `has`."""
    var s = Search[R](len(g), rule.copy())
    s.visit(g, r)
    return s.seen.copy()


def length_sets(g: Adj, r: Int, memory: Int) raises -> List[List[Bool]]:
    """`length_sets_under` for the rules named by a number."""
    if memory == TRAIL:
        return length_sets_under(g, r, Trail())
    return length_sets_under(g, r, Runs(memory))


def has(sets: List[List[Bool]], u: Int, d: Int) -> Bool:
    """d is in D(u)."""
    return d < len(sets[u]) and sets[u][d]


def unfold_under[R: Rule](g: Adj, r: Int, rule: R) raises -> Step:
    """U(G, r) under `rule`: ud - w(d+1) for d in D(u) and w in N[u]."""
    var s = Search[R](len(g), rule.copy())
    s.visit(g, r)
    var deepest = 0
    for row in s.seen:
        deepest = max(deepest, len(row))
    var n = len(g)
    var index = List[Int](length=(deepest + 1) * n, fill=-1)
    index[r] = 0
    for u in range(n):
        for d in range(len(s.seen[u])):
            if s.seen[u][d]:
                index[(d + 1) * n + u] = 0
                for w in g[u]:
                    index[(d + 1) * n + w] = 0
    var vertex = List[Int]()
    var depth = List[Int]()
    for d in range(deepest + 1):
        for v in range(n):
            if index[d * n + v] == 0:
                index[d * n + v] = len(vertex)
                vertex.append(v)
                depth.append(d)
    var h = Adj()
    for _ in range(len(vertex)):
        h.append(List[Int]())
    for u in range(n):
        for d in range(len(s.seen[u])):
            if s.seen[u][d]:
                var a = index[d * n + u]
                var b = index[(d + 1) * n + u]
                h[a].append(b)
                h[b].append(a)
                for w in g[u]:
                    var c = index[(d + 1) * n + w]
                    h[a].append(c)
                    h[c].append(a)
    return Step(h^, vertex^, depth^, deepest - 1, s.steps)


def advance[R: Rule](mut g: Adj, mut rule: R, r: Int) raises -> Step:
    """One step of a history: replaces G by U(G, r) and the rule by its rule
    there, and returns the unfolding."""
    var step = unfold_under(g, r, rule)
    rule = rule.over(g, step.graph, step.vertex)
    g = step.graph.copy()
    return step^


def unfold(g: Adj, r: Int, memory: Int) raises -> Step:
    """`unfold_under` for the rules named by a number."""
    if memory == TRAIL:
        return unfold_under(g, r, Trail())
    return unfold_under(g, r, Runs(memory))


def edges(g: Adj) -> Int:
    var total = 0
    for row in g:
        total += len(row)
    return total // 2


def top_degree(g: Adj) -> Int:
    var top = 0
    for row in g:
        top = max(top, len(row))
    return top


def distances(g: Adj, r: Int) -> List[Int]:
    var dist = List[Int](length=len(g), fill=-1)
    dist[r] = 0
    var queue: List[Int] = [r]
    var head = 0
    while head < len(queue):
        var v = queue[head]
        head += 1
        for w in g[v]:
            if dist[w] < 0:
                dist[w] = dist[v] + 1
                queue.append(w)
    return dist^
