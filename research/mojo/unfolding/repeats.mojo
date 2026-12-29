"""Unfolding under any repeat rule, by plain search (docs/other-rules/repeat-rules.md).

A rule says when a walk stops (a stopping rule), and U(G, r) is the merge of the
walks that have not stopped, each with one more step, by (end vertex, length).
Only the rule differs between variants: `Search` and `unfold_under` are generic
over it, and rules combine with `Both` and `Either`. Independent of the path search in
`unfolding.graph`, so it also serves as a check on it.
"""

comptime Adj = List[List[Int]]
comptime BUDGET = 100_000_000
# `unfold(g, r, memory)`: memory >= 1 is `Runs(memory)`, TRAIL is `Trail()`.
comptime TRAIL = 0


trait Rule(Copyable, Movable, Deinitable):
    """A stopping rule, kept up to date as a walk grows and shrinks, so a search
    never looks back along the walk."""

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        """Whether a walk that has come along `walk` may go on after stepping to
        w. If so the step is remembered; if not, nothing changes."""
        ...

    def leave(mut self):
        """Forgets the last step entered."""
        ...

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        """The rule on H = U(G, r), given the vertex of G and the depth of each
        node of H."""
        ...

    def name(self) -> String:
        """What stored results of this rule are filed under."""
        ...


struct Used(Copyable, Movable):
    """What a walk has used, one entry a step, for rules that end a walk on its
    first repeat. Uses are numbers of 0 or more."""

    var taken: List[Bool]
    var spent: List[Int]

    def __init__(out self):
        self.taken = List[Bool]()
        self.spent = List[Int]()

    def take(mut self, use: Int) -> Bool:
        """False, and no entry, when `use` is taken already."""
        if use >= len(self.taken):
            self.taken.resize(2 * use + 1, False)
        elif self.taken[use]:
            return False
        self.taken[use] = True
        self.spent.append(use)
        return True

    def skip(mut self) -> Bool:
        """A step that uses nothing."""
        self.spent.append(-1)
        return True

    def undo(mut self):
        var use = self.spent.pop()
        if use >= 0:
            self.taken[use] = False


struct Runs(Rule):
    """A walk ends on its first repeated run of `length` vertices. Length 1 is
    the unfolder's rule: it ends on its first repeated vertex."""

    var length: Int
    var used: Used

    def __init__(out self, length: Int):
        self.length = length
        self.used = Used()

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        if len(walk) + 1 < self.length:
            return self.used.skip()
        var code = 0
        for i in range(len(walk) - self.length + 1, len(walk)):
            code = code * len(g) + walk[i]
        return self.used.take(code * len(g) + w)

    def leave(mut self):
        self.used.undo()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self(self.length)

    def name(self) -> String:
        return "ur" if self.length == 1 else String("runs", self.length)


struct Trail(Rule):
    """A walk ends on its first repeated edge, in either direction; a stay is a
    loop, an edge of its own."""

    var used: Used

    def __init__(out self):
        self.used = Used()

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        if not walk:
            return self.used.skip()
        var u = walk[len(walk) - 1]
        return self.used.take(min(u, w) * len(g) + max(u, w))

    def leave(mut self):
        self.used.undo()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self()

    def name(self) -> String:
        return "trail"


struct EdgeBirth(Rule):
    """A walk ends on its first repeated birth node, so edges born at one node
    count as one. A stay at u is born at u; every other edge of U(G, r) is born
    where the edge of G under it was. The walks that go on are rainbow walks,
    with birth nodes as the colours."""

    var classes: Adj
    """`classes[u][i]`: the birth node of the edge from u to its i-th neighbour."""
    var first: Int
    """The number of the node at vertex 0; vertex u's is first + u. Smaller
    numbers are nodes of earlier graphs."""
    var used: Used

    def __init__(out self, var classes: Adj = Adj(), first: Int = 0):
        # A single vertex has no edges, so the default is the rule on G_1.
        self.classes = classes^
        self.first = first
        self.used = Used()

    def of(self, g: Adj, u: Int, w: Int) -> Int:
        """The birth node of the step u -> w."""
        if u == w:
            return self.first + u
        for i in range(len(g[u])):
            if g[u][i] == w:
                return self.classes[u][i]
        return -1

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        if not walk:
            return self.used.skip()
        return self.used.take(self.of(g, walk[len(walk) - 1], w))

    def leave(mut self):
        self.used.undo()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        var classes = Adj()
        for a in range(len(h)):
            var row = List[Int]()
            for b in h[a]:
                row.append(self.of(g, vertex[a], vertex[b]))
            classes.append(row^)
        return Self(classes^, self.first + len(g))

    def name(self) -> String:
        return "edge-birth"

    def count(self) -> Int:
        """The distinct birth nodes on the edges of this graph."""
        var seen = Dict[Int, Bool]()
        for row in self.classes:
            for c in row:
                seen[c] = True
        return len(seen)


struct NodeBirth(Rule):
    """A walk ends on its first repeated birth node among its nodes, so nodes
    born at one node count as one. A node's birth node is the node of the graph
    before that it stands over, its column; a stay therefore repeats."""

    var at: List[Int]
    """The birth node of each node, as its number in the graph before."""
    var used: Used

    def __init__(out self, var at: List[Int] = [0]):
        self.at = at^
        self.used = Used()

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        return self.used.take(self.at[w])

    def leave(mut self):
        self.used.undo()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self(vertex.copy())

    def name(self) -> String:
        return "node-birth"


struct EdgeBefore(Rule):
    """A walk ends on its first repeated edge of the graph before: edges lying
    over one edge count as one. A stay is a new edge, of its own."""

    var at: List[Int]
    """The column of each node."""
    var used: Used

    def __init__(out self, var at: List[Int] = [0]):
        self.at = at^
        self.used = Used()

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        if not walk:
            return self.used.skip()
        var u = walk[len(walk) - 1]
        if u == w:
            return self.used.take(2 * w)
        var a = self.at[u]
        var b = self.at[w]
        return self.used.take(2 * (min(a, b) * len(g) + max(a, b)) + 1)

    def leave(mut self):
        self.used.undo()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self(vertex.copy())

    def name(self) -> String:
        return "edge-before"


struct Column(Rule):
    """A walk ends on first coming back to a column it has left. A node's column
    is the node of the graph before that it stands over."""

    var at: List[Int]
    """The column of each node."""
    var used: Used

    def __init__(out self, var at: List[Int] = [0]):
        self.at = at^
        self.used = Used()

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        if walk and self.at[walk[len(walk) - 1]] == self.at[w]:
            return self.used.skip()
        return self.used.take(self.at[w])

    def leave(mut self):
        self.used.undo()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self(vertex.copy())

    def name(self) -> String:
        return "column"


struct Depth(Rule):
    """A walk ends on its first repeated depth, that is, moment of the graph it
    walks."""

    var of: List[Int]
    """The depth of each node."""
    var used: Used

    def __init__(out self, var of: List[Int] = [0]):
        self.of = of^
        self.used = Used()

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        return self.used.take(self.of[w])

    def leave(mut self):
        self.used.undo()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self(depth.copy())

    def name(self) -> String:
        return "depth"


struct Both[A: Rule, B: Rule](Rule):
    """Ends a walk as soon as either rule does."""

    var first: Self.A
    var second: Self.B

    def __init__(out self, var first: Self.A, var second: Self.B):
        self.first = first^
        self.second = second^

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        if not self.first.enter(g, walk, w):
            return False
        if not self.second.enter(g, walk, w):
            self.first.leave()
            return False
        return True

    def leave(mut self):
        self.second.leave()
        self.first.leave()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self(self.first.over(g, h, vertex, depth), self.second.over(g, h, vertex, depth))

    def name(self) -> String:
        return self.first.name() + "+" + self.second.name()


struct Either[A: Rule, B: Rule](Rule):
    """Ends a walk only when both rules have ended it."""

    var first: Self.A
    var second: Self.B
    var past_first: Int
    """The steps taken since the first rule ended the walk."""
    var past_second: Int

    def __init__(out self, var first: Self.A, var second: Self.B):
        self.first = first^
        self.second = second^
        self.past_first = 0
        self.past_second = 0

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        var a = self.past_first == 0 and self.first.enter(g, walk, w)
        var b = self.past_second == 0 and self.second.enter(g, walk, w)
        if not (a or b):
            return False
        self.past_first += Int(not a)
        self.past_second += Int(not b)
        return True

    def leave(mut self):
        if self.past_first:
            self.past_first -= 1
        else:
            self.first.leave()
        if self.past_second:
            self.past_second -= 1
        else:
            self.second.leave()

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self(self.first.over(g, h, vertex, depth), self.second.over(g, h, vertex, depth))

    def name(self) -> String:
        return self.first.name() + "|" + self.second.name()


def stopping_time[R: Rule](g: Adj, walk: List[Int], rule: R) -> Int:
    """The first step of `walk` that `rule` does not let it go on from, or
    len(walk) when it may go on to the end. `walk` lists vertices; step i arrives
    at walk[i]."""
    var here = rule.copy()
    var so_far = List[Int]()
    for i in range(len(walk)):
        if not here.enter(g, so_far, walk[i]):
            return i
        so_far.append(walk[i])
    return len(walk)


struct Search[R: Rule](Movable):
    """Every walk the rule admits from one root, keeping only where they end."""

    var rule: Self.R
    var seen: List[List[Bool]]
    """Entry `seen[v]`: by length d, whether an admitted walk of d steps ends at v."""
    var walk: List[Int]
    var longest: List[Int]
    """The first of the longest admitted walks, as its vertices."""
    var steps: Int

    def __init__(out self, n: Int, var rule: Self.R):
        self.rule = rule^
        self.seen = List[List[Bool]]()
        for _ in range(n):
            self.seen.append(List[Bool]())
        self.walk = List[Int]()
        self.longest = List[Int]()
        self.steps = 0

    def visit(mut self, g: Adj, w: Int):
        if self.steps >= BUDGET or not self.rule.enter(g, self.walk, w):
            return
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
        self.rule.leave()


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
    rule = rule.over(g, step.graph, step.vertex, step.depth)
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
