"""Walk rules that trim by what one walk has repeated, across all the graphs it
walks (docs/other-rules/repeat-rules.md, section 8).

A walk's stretch on one graph is a walk on the graph before: its names with the
last entry removed. A repeat is a return of that stretch to a vertex. Each rule
says which repeats one walk may make:

- standard: the first repeat ends the stretch, and nothing is remembered;
- shapes, whole: the first repeat ends the stretch, and its (tail, loop) is new;
- lengths, whole: the first repeat ends the stretch, and its loop length is new;
- lengths, pieces: no two returns have the same length;
- shapes, pieces: no two returns go through the same pattern, up to renaming.

U(G, x, spent) merges the walks on G from x that the rule allows by (end, length),
and a walk may jump at any time, as in the total unfolding. This is not the
`Rule` of repeats.mojo: there the repeating step is taken and nothing is
remembered at a jump.
"""

from unfolding.repeats import Adj

comptime STANDARD = 0
comptime SHAPES = 1
comptime LENGTHS = 2
comptime LENGTH_PIECES = 3
comptime SHAPE_PIECES = 4
comptime BUDGET = 20_000_000
"""The most steps of one search, and the most nodes of one graph."""


def rule_name(rule: Int) -> String:
    var names: List[String] = [
        "standard", "shapes, whole", "lengths, whole", "lengths, pieces", "shapes, pieces"
    ]
    return names[rule]


# ------------------------------------------------------------------ the rules


def shape(walk: List[Int], start: Int) -> String:
    """The stretch walk[start:] up to renaming: each vertex named by its first appearance."""
    var seen = List[Int]()
    var out = String("")
    for i in range(start, len(walk)):
        var at = -1
        for j in range(len(seen)):
            if seen[j] == walk[i]:
                at = j
                break
        if at < 0:
            at = len(seen)
            seen.append(walk[i])
        out += String(at, ".")
    return out


struct Memory(Movable):
    """The rule, and the numbers it gives to patterns."""

    var rule: Int
    var shapes: Dict[String, Int]

    def __init__(out self, rule: Int):
        self.rule = rule
        self.shapes = Dict[String, Int]()

    def step(mut self, mut walk: List[Int], w: Int, mut spent: List[Int], mut closed: Bool) raises -> Bool:
        """Takes the walk on to w, if the rule allows it: appends w, adds what the
        step spends, and sets `closed` when the stretch can go no further.
        Otherwise changes nothing and returns False."""
        var n = len(walk)
        var fresh = List[Int]()
        var lasso = self.rule <= LENGTHS
        for j in range(n - 1, -1, -1):
            if walk[j] != w:
                continue
            var use = n - j
            if self.rule == SHAPES:
                use += 1000 * j
            elif self.rule == SHAPE_PIECES:
                var piece = walk[j:n]
                var cut = List[Int](piece)
                cut.append(w)
                var key = shape(cut, 0)
                if key not in self.shapes:
                    self.shapes[key] = len(self.shapes)
                use = self.shapes[key]
            if self.rule != STANDARD:
                if use in spent or use in fresh:
                    return False
                fresh.append(use)
            if lasso:
                closed = True
                break
        walk.append(w)
        for use in fresh:
            spent.append(use)
        return True


# ----------------------------------------------------------------- unfolding


struct Graph(Copyable, Movable):
    var adj: Adj
    var names: List[List[Int]]
    var alive: List[Bool]
    """Whether some walk ending at each node can take another step (unless the
    graph was cut there)."""

    def __init__(out self, var adj: Adj, var names: List[List[Int]]):
        self.alive = List[Bool](length=len(adj), fill=True)
        self.adj = adj^
        self.names = names^

    def edges(self) -> Int:
        var total = 0
        for row in self.adj:
            total += len(row)
        return total // 2

    def key(self) -> String:
        var out = String("")
        for v in range(len(self.adj)):
            for e in self.names[v]:
                out += String(e, ",")
            out += ":"
            for w in self.adj[v]:
                out += String(w, " ")
            out += ";"
        return out


def last(word: List[Int]) -> Int:
    return word[len(word) - 1] if len(word) else 0


struct Unfolding(Movable):
    """U(g, x, spent) cut at `bound` steps, built by taking every walk."""

    var h: Graph
    var at: Dict[Int, Int]
    """(vertex, length) -> node of h."""
    var width: Int
    var seen: Dict[Int, Bool]
    var steps: Int
    var complete: Bool

    def __init__(out self, g: Graph, x: Int, spent: List[Int], mut memory: Memory, bound: Int) raises:
        self.h = Graph(Adj(), List[List[Int]]())
        self.at = Dict[Int, Int]()
        self.width = len(g.adj)
        self.seen = Dict[Int, Bool]()
        self.steps = 0
        self.complete = True
        var root = self.node(g, x, x, 0)
        var walk: List[Int] = [x]
        var mine = spent.copy()
        self.search(g, x, memory, walk, mine, root, bound)

    def node(mut self, g: Graph, x: Int, v: Int, d: Int) raises -> Int:
        var key = d * self.width + v
        if key not in self.at:
            self.at[key] = len(self.h.adj)
            var name = g.names[v].copy()
            name.append(last(g.names[x]) + 1 + d)
            self.h.names.append(name^)
            self.h.adj.append(List[Int]())
            self.h.alive.append(False)
        return self.at[key]

    def search(
        mut self, g: Graph, x: Int, mut memory: Memory, mut walk: List[Int],
        mut spent: List[Int], here: Int, bound: Int,
    ) raises:
        var d = len(walk) - 1
        if d >= bound or not self.complete:
            return
        var v = walk[d]
        for i in range(-1, len(g.adj[v])):
            var w = v if i < 0 else g.adj[v][i]
            var mark = len(spent)
            var closed = False
            if not memory.step(walk, w, spent, closed):
                continue
            self.h.alive[here] = True
            self.steps += 1
            if self.steps > BUDGET:
                self.complete = False
            var there = self.node(g, x, w, d + 1)
            var edge = here * BUDGET + there
            if edge not in self.seen:
                self.seen[edge] = True
                self.h.adj[here].append(there)
                self.h.adj[there].append(here)
            if not closed:
                self.search(g, x, memory, walk, spent, there, bound)
            _ = walk.pop()
            spent.shrink(mark)


# ------------------------------------------------------ all walks of n moves


def list_text(word: List[Int]) -> String:
    var out = String("[")
    for i in range(len(word)):
        out += String(", " if i > 0 else "", word[i])
    return out + "]"


struct Walks(Movable):
    """Every walk of the total unfolding under a rule, to a number of moves."""

    var memory: Memory
    var moves: Int
    var graphs: List[Graph]
    var made: Dict[String, Int]
    var ids: Dict[String, Int]
    var count: List[Int]
    """Walks of t moves."""
    var repeating: List[Int]
    """Walks of t moves that have made a repeat on their last graph."""
    var labels: List[Dict[String, Bool]]
    """Names reached at time t."""
    var arrows: List[Dict[String, Bool]]
    """Moves made from time t - 1 to time t, as pairs of names."""
    var most: Int
    """The most repeats a walk has made."""

    def __init__(out self, rule: Int, moves: Int) raises:
        self.memory = Memory(rule)
        self.moves = moves
        self.graphs = [Graph([List[Int]()], [List[Int]()])]
        self.made = Dict[String, Int]()
        self.ids = Dict[String, Int]()
        self.count = List[Int](length=moves + 1, fill=0)
        self.repeating = List[Int](length=moves + 1, fill=0)
        self.labels = List[Dict[String, Bool]]()
        self.arrows = List[Dict[String, Bool]]()
        for _ in range(moves + 1):
            self.labels.append(Dict[String, Bool]())
            self.arrows.append(Dict[String, Bool]())
        self.most = 0
        self.count[0] = 1
        self.labels[0]["[]"] = True
        if moves > 0:
            var start: List[Int] = [0]
            var none = List[Int]()
            var again = none.copy()
            self.arrive(1, "[]", self.name(0, start), False)
            self.go(0, start, none, again, 1, False, 0)

    def name(self, g: Int, walk: List[Int]) -> String:
        """The name of the node a walk on graph g stands at, in U(g, walk[0])."""
        var word = self.graphs[g].names[walk[len(walk) - 1]].copy()
        word.append(last(self.graphs[g].names[walk[0]]) + len(walk))
        return list_text(word)

    def arrive(mut self, t: Int, source: String, target: String, repeated: Bool):
        self.count[t] += 1
        self.repeating[t] += Int(repeated)
        self.labels[t][target] = True
        self.arrows[t][source + " " + target] = True

    def above(mut self, g: Int, x: Int, spent: List[Int], bound: Int) raises -> Int:
        """The number of U(graph g, x, spent) cut at `bound`, kept for reuse."""
        var key = String(g, " ", x, " ", bound)
        for use in spent:
            key += String(" ", use)
        if key not in self.made:
            var u = Unfolding(self.graphs[g], x, spent, self.memory, bound)
            if not u.complete:
                raise Error("over budget")
            var text = u.h.key()
            if text not in self.ids:
                self.ids[text] = len(self.graphs)
                self.graphs.append(u.h.copy())
            self.made[key] = self.ids[text]
        return self.made[key]

    def go(
        mut self, g: Int, mut walk: List[Int], mut entry: List[Int], mut spent: List[Int],
        t: Int, closed: Bool, repeats: Int,
    ) raises:
        """Extends a walk of t moves that has come along `walk` on graph g,
        having had `entry` spent when it got there and `spent` now."""
        self.most = max(self.most, repeats)
        if t == self.moves:
            return
        var here = self.name(g, walk)
        var v = walk[len(walk) - 1]
        if not closed:
            for i in range(-1, len(self.graphs[g].adj[v])):
                var w = v if i < 0 else self.graphs[g].adj[v][i]
                var mark = len(spent)
                var done = False
                var again = w in walk
                if not self.memory.step(walk, w, spent, done):
                    continue
                self.arrive(t + 1, here, self.name(g, walk), again)
                self.go(g, walk, entry, spent, t + 1, done, repeats + Int(again))
                _ = walk.pop()
                spent.shrink(mark)
        # the jump: to the root of U(H, y), H = U(g, walk[0], entry), y where we stand
        var bound = len(walk) - 1 + (self.moves - t - 1)
        var h = self.above(g, walk[0], entry, bound)
        var y = -1
        for a in range(len(self.graphs[h].names)):
            if list_text(self.graphs[h].names[a]) == here:
                y = a
                break
        if y < 0:
            raise Error("a walk stands on a node its graph does not have: " + here)
        var next: List[Int] = [y]
        var now = spent.copy()
        var then = spent.copy()
        self.arrive(t + 1, here, self.name(h, next), False)
        self.go(h, next, now, then, t + 1, False, repeats)


# ------------------------------------------------------- graphs of a history


def whole(g: Graph, x: Int, spent: List[Int], mut memory: Memory) raises -> Tuple[Graph, Bool]:
    var u = Unfolding(g, x, spent, memory, BUDGET)
    return (u.h.copy(), u.complete)


def origin(rule: Int, levels: Int) raises:
    """Every jump from the root before moving: nothing is ever spent."""
    var memory = Memory(rule)
    var g = Graph([List[Int]()], [List[Int]()])
    var line = String("  ", rule_name(rule), ": 1/0")
    for _ in range(1, levels):
        var made = whole(g, 0, List[Int](), memory)
        g = made[0].copy()
        if not made[1]:
            line += String(", then over ", len(g.adj), " nodes (search stopped)")
            break
        line += String(", ", len(g.adj), "/", g.edges())
        print(line, flush=True)
        if len(g.adj) > 2000:
            break
    print(line, flush=True)


struct State(Copyable, Movable):
    """A walk that has just jumped: it walks graph g from x."""

    var g: Graph
    var x: Int
    var spent: List[Int]

    def __init__(out self, var g: Graph, x: Int, var spent: List[Int]):
        self.g = g^
        self.x = x
        self.spent = spent^


def lassos(
    mut memory: Memory, state: State, mut walk: List[Int], mut spent: List[Int],
    mut ends: List[List[Int]], mut steps: Int,
) raises:
    """Every stretch from state.x that ends on an allowed first repeat."""
    var v = walk[len(walk) - 1]
    for i in range(-1, len(state.g.adj[v])):
        var w = v if i < 0 else state.g.adj[v][i]
        var mark = len(spent)
        var closed = False
        var again = w in walk
        if not memory.step(walk, w, spent, closed):
            continue
        steps += 1
        if steps > BUDGET // 10:
            raise Error("over budget")
        if again:
            ends.append(walk.copy())
        else:
            lassos(memory, state, walk, spent, ends, steps)
        _ = walk.pop()
        spent.shrink(mark)


def followers(mut memory: Memory, state: State) raises -> List[State]:
    """The walks that go on by making a repeat on the graph of `state`: a stretch
    to its first repeat, then the jump. All stand in one graph, U(state.g,
    state.x, state.spent). Empty when no walk can repeat."""
    var walk: List[Int] = [state.x]
    var spent = state.spent.copy()
    var ends = List[List[Int]]()
    var steps = 0
    var out = List[State]()
    lassos(memory, state, walk, spent, ends, steps)
    if not ends:
        return out^
    var made = whole(state.g, state.x, state.spent, memory)
    if not made[1]:
        raise Error("over budget")
    var h = made[0].copy()
    var index = Dict[String, Int]()
    for a in range(len(h.names)):
        index[list_text(h.names[a])] = a
    for end in ends:
        var word = state.g.names[end[len(end) - 1]].copy()
        word.append(last(state.g.names[state.x]) + len(end))
        var y = index[list_text(word)]
        var now = state.spent.copy()
        var replay: List[Int] = [state.x]
        for i in range(1, len(end)):
            var closed = False
            _ = memory.step(replay, end[i], now, closed)
        sort(now)
        out.append(State(h.copy(), y, now^))
    return out^


def start() -> State:
    """The walk on G1, the single vertex, with nothing spent."""
    return State(Graph([List[Int]()], [List[Int]()]), 0, List[Int]())


def eager(rule: Int, levels: Int, keep: Int) raises:
    """The walks that make a repeat on every graph: on each graph, a stretch to
    its first repeat, then the jump. Reports the sizes of the graphs they stand
    in, over all such walks (at most `keep` per level are followed)."""
    var memory = Memory(rule)
    var level = List[State]()
    level.append(start())
    print("  ", rule_name(rule), sep="")
    for k in range(1, levels):
        var next = List[State]()
        var seen = Dict[String, Bool]()
        var low = BUDGET
        var high = 0
        var low_edges = 0
        var high_edges = 0
        var stuck = 0
        var cut = False
        for s in level:
            var made = List[State]()
            try:
                made = followers(memory, s)
            except:
                cut = True
                continue
            if not made:
                stuck += 1
                continue
            var edges = made[0].g.edges()
            if len(made[0].g.adj) < low:
                low = len(made[0].g.adj)
                low_edges = edges
            if len(made[0].g.adj) > high:
                high = len(made[0].g.adj)
                high_edges = edges
            for f in made:
                var key = f.g.key() + String("|", f.x)
                for use in f.spent:
                    key += String(" ", use)
                if key not in seen:
                    seen[key] = True
                    if len(next) < keep:
                        next.append(f.copy())
                    else:
                        cut = True
        var line = String("    repeat ", k, ": ")
        if high:
            line += String("G", k + 1, " has ", low, "/", low_edges)
            if high != low or high_edges != low_edges:
                line += String(" to ", high, "/", high_edges)
            line += String(" nodes/edges; ", len(next), " walks go on")
        else:
            line += "beyond the budget" if cut else "no walk can repeat"
        line += String(" (", stuck, " of ", len(level), " cannot repeat again)")
        if cut:
            line += " [not all followed]"
        print(line, flush=True)
        if not next:
            return
        level = next^
