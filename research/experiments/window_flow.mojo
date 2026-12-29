"""Checks of docs/other-rules/memory-ladder.md. From research/ (about a minute):

    mojo run -I mojo -I experiments experiments/window_flow.mojo

The flow of `unfolding.windows` against plain search, the exchanges on many
graphs, the range D(u) at m = 3, the fourth graph at m = 3, and the sizes when
walks are merged by memory.
"""

from std.random import seed, random_ui64
from memories import rooted_graphs, describe
from unfolding.repeats import Adj, distances, edges, unfold
from unfolding.windows import States, longest_walk, steps_with_pieces, interval_certified


struct Plain(Movable):
    """Every walk from a root with no repeated run, by search, with a budget."""

    var seen: List[List[Bool]]
    var used: List[Bool]
    var walk: List[Int]
    var left: Int

    def __init__(out self, n: Int, m: Int, budget: Int):
        self.seen = List[List[Bool]]()
        for _ in range(n):
            self.seen.append(List[Bool]())
        var runs = 1
        for _ in range(m):
            runs *= n
        self.used = List[Bool](length=runs, fill=False)
        self.walk = List[Int]()
        self.left = budget

    def visit(mut self, g: Adj, m: Int, w: Int):
        if self.left <= 0:
            return
        var code = -1
        if len(self.walk) + 1 >= m:
            code = 0
            for i in range(len(self.walk) - m + 1, len(self.walk)):
                code = code * len(g) + self.walk[i]
            code = code * len(g) + w
            if self.used[code]:
                return
            self.used[code] = True
        self.left -= 1
        var d = len(self.walk)
        while len(self.seen[w]) <= d:
            self.seen[w].append(False)
        self.seen[w][d] = True
        self.walk.append(w)
        self.visit(g, m, w)
        for x in g[w]:
            self.visit(g, m, x)
        _ = self.walk.pop()
        if code >= 0:
            self.used[code] = False


def compare(m: Int, most: Int, transitions: Int, budget: Int) raises:
    """Search against the flow bound on every rooted graph on at most `most`
    vertices with at most `transitions` runs of m."""
    var checked = 0
    var cut = 0
    var ends = 0
    var short = 0
    var holes = 0
    for g in rooted_graphs(most):
        var states = States(g, m)
        if len(states.tail) > transitions:
            continue
        var s = Plain(len(g), m, budget)
        s.visit(g, m, 0)
        if s.left <= 0:
            cut += 1
            continue
        checked += 1
        var dist = distances(g, 0)
        for u in range(len(g)):
            ends += 1
            var longest = len(s.seen[u]) - 1
            var bound = longest_walk(states, m, 0, u)[0]
            # walks too short to hold a run are all allowed
            if longest >= m - 1 and longest != bound or bound > longest:
                short += 1
                if short <= 2:
                    print("    differ:", describe(g), "to", u, "search", longest, "flow", bound)
            for d in range(dist[u], longest + 1):
                if not s.seen[u][d]:
                    holes += 1
                    if holes <= 2:
                        print("    hole:", describe(g), "to", u, "length", d, "of", longest)
                    break
    print(
        "m = ", m, ": ", checked, " rooted graphs (<= ", most, " vertices, <= ", transitions, " transitions, ",
        cut, " cut off), ", ends, " ends: ", short, " where search falls short of the flow, ", holes,
        " with a missing length", sep="",
    )


def certify(m: Int, graphs: List[Adj], what: String) raises:
    """The exchanges on every end of every graph: how often one walk results."""
    var ends = 0
    var apart = 0
    for g in graphs:
        var states = States(g, m)
        for u in range(len(g)):
            var got = longest_walk(states, m, 0, u)
            if got[0] < 0:
                continue
            ends += 1
            if got[1] != 1:
                apart += 1
                if apart <= 2:
                    print("    in", got[1], "pieces:", describe(g), "to", u)
    print("m = ", m, ", ", what, ": ", ends, " ends, ", apart, " left in pieces", sep="")


def hubs(count: Int, most: Int, seed_: Int) -> List[Adj]:
    """Trees grown towards high degree, plus a few edges: hubs and leaves."""
    seed(seed_)
    var out = List[Adj]()
    for _ in range(count):
        var n = Int(random_ui64(4, UInt64(most)))
        var g = Adj()
        g.append(List[Int]())
        var ends: List[Int] = [0]
        for v in range(1, n):
            var w = ends[Int(random_ui64(0, UInt64(len(ends) - 1)))]
            g.append([w])
            g[w].append(v)
            ends.append(w)
            ends.append(v)
            ends.append(w)
        for _ in range(Int(random_ui64(0, 3))):
            var a = Int(random_ui64(0, UInt64(n - 1)))
            var b = Int(random_ui64(0, UInt64(n - 1)))
            if a != b and b not in g[a]:
                g[a].append(b)
                g[b].append(a)
        out.append(g^)
    return out^


def certify_intervals(graphs: List[Adj], what: String) raises:
    var ends = 0
    var open = 0
    var worst = 0
    for g in graphs:
        var states = States(g, 3)
        for u in range(len(g)):
            var longest = longest_walk(states, 3, 0, u)[0]
            if longest < 1:
                continue
            ends += 1
            worst = max(worst, longest - steps_with_pieces(states, 0, u))
            open += Int(not interval_certified(states, len(g), 0, u, longest))
    print(
        "D(u) an interval, m = 3, ", what, ": ", ends, " ends, ", open, " not certified; holding every piece costs at most ",
        worst, " steps", sep="",
    )


struct Trails(Movable):
    """Every end and length of a trail in the state digraph from a state
    starting at r, keeping one trail per (transitions used, last state)."""

    var next: List[List[Int]]
    """Of each state, its transitions."""
    var met: Dict[String, Bool]
    var seen: List[List[Bool]]
    var budget: Int

    def __init__(out self, states: States, vertices: Int, budget: Int):
        self.next = List[List[Int]]()
        for _ in range(len(states.run)):
            self.next.append(List[Int]())
        for i in range(len(states.tail)):
            self.next[states.tail[i]].append(i)
        self.met = Dict[String, Bool]()
        self.seen = List[List[Bool]]()
        for _ in range(vertices):
            self.seen.append(List[Bool]())
        self.budget = budget

    def visit(mut self, states: States, m: Int, at: Int, used: UInt64, steps: Int):
        var key = String(at, ":", used)
        if len(self.met) >= self.budget or key in self.met:
            return
        self.met[key] = True
        var u = states.run[at][len(states.run[at]) - 1]
        var d = steps + m - 2
        while len(self.seen[u]) <= d:
            self.seen[u].append(False)
        self.seen[u][d] = True
        var out = self.next[at].copy()
        for i in out:
            if not (used >> UInt64(i)) & 1:
                self.visit(states, m, states.head[i], used | (UInt64(1) << UInt64(i)), steps + 1)


def intervals(m: Int, most: Int, transitions: Int, budget: Int) raises:
    """Is every length from dist(u) to the longest a walk? On every rooted graph
    on at most `most` vertices whose runs of m fit in a machine word."""
    var checked = 0
    var cut = 0
    var ends = 0
    var holes = 0
    for g in rooted_graphs(most):
        var states = States(g, m)
        if len(states.tail) > transitions:
            continue
        var t = Trails(states, len(g), budget)
        for s in range(len(states.run)):
            if states.run[s][0] == 0:
                t.visit(states, m, s, 0, 0)
        if len(t.met) >= budget:
            cut += 1
            continue
        checked += 1
        var dist = distances(g, 0)
        for u in range(len(g)):
            ends += 1
            var longest = len(t.seen[u]) - 1
            if longest != longest_walk(states, m, 0, u)[0]:
                raise Error("search differs from the flow: " + describe(g))
            # walks of under m - 2 steps hold no state and are all allowed
            for d in range(max(dist[u], m - 2), longest + 1):
                if not t.seen[u][d]:
                    holes += 1
                    if holes <= 3:
                        print("    hole:", describe(g), "to", u, "length", d, "of", longest)
                    break
    print(
        "lengths, m = ", m, ": ", checked, " rooted graphs (<= ", most, " vertices, <= ", transitions,
        " transitions, ", cut, " cut off), ", ends, " ends, ", holes, " with a missing length", sep="",
    )


def history(m: Int) raises:
    """G2 and G3 of the always-origin history built by search, and G4 counted:
    every length from dist(u) to the flow bound, which `steps_with_pieces`
    certifies at m = 3."""
    var g: Adj = [List[Int]()]
    for k in range(2, 4):
        g = unfold(g, 0, m).graph.copy()
        print("  m = ", m, ", G", k, ": nodes ", len(g), ", edges ", edges(g), sep="")
    var states = States(g, m)
    var dist = distances(g, 0)
    var lengths = List[List[Bool]]()
    var deepest = 0
    for u in range(len(g)):
        var longest = longest_walk(states, m, 0, u)
        if longest[1] != 1:
            raise Error("no single walk")
        if not interval_certified(states, len(g), 0, u, longest[0]):
            raise Error("a length may be missing")
        deepest = max(deepest, longest[0])
        var row = List[Bool](length=longest[0] + 1, fill=False)
        for d in range(dist[u], longest[0] + 1):
            row[d] = True
        lengths.append(row^)
    var nodes = Dict[Int, Bool]()
    nodes[0] = True
    var joins = 0
    for u in range(len(g)):
        var near = g[u].copy()
        near.append(u)
        for d in range(len(lengths[u])):
            if lengths[u][d]:
                for w in near:
                    nodes[(d + 1) * len(g) + w] = True
                    joins += 1
    print("  m = ", m, ", G4: nodes ", len(nodes), ", edges ", joins, ", longest walk on G3 ", deepest, sep="")


struct ByMemory(Movable):
    """U(G, r) with the walks merged by (last m vertices, length) instead of
    (last vertex, length): every walk with no repeated run of m, and one more
    step."""

    var index: Dict[String, Int]
    var joins: Dict[String, Bool]
    var edges: List[Tuple[Int, Int]]
    var used: Dict[String, Bool]
    var walk: List[Int]
    var left: Int

    def __init__(out self, budget: Int):
        self.index = Dict[String, Int]()
        self.joins = Dict[String, Bool]()
        self.edges = List[Tuple[Int, Int]]()
        self.used = Dict[String, Bool]()
        self.walk = List[Int]()
        self.left = budget

    def node(mut self, m: Int) -> Int:
        var key = String(len(self.walk), ":")
        for i in range(max(0, len(self.walk) - m), len(self.walk)):
            key += String(self.walk[i], ",")
        if key not in self.index:
            self.index[key] = len(self.index)
        return self.index.get(key, -1)

    def visit(mut self, g: Adj, m: Int):
        """The walk so far may go on: take each step, and go on from it unless
        it repeats a run."""
        var here = self.node(m)
        var near = g[self.walk[len(self.walk) - 1]].copy()
        near.append(self.walk[len(self.walk) - 1])
        for w in near:
            if self.left <= 0:
                return
            self.left -= 1
            self.walk.append(w)
            var there = self.node(m)
            var key = String(here, "-", there)
            if key not in self.joins:
                self.joins[key] = True
                self.edges.append((here, there))
            var run = String()
            if len(self.walk) >= m:
                for i in range(len(self.walk) - m, len(self.walk)):
                    run += String(self.walk[i], ",")
            if not run or run not in self.used:
                if run:
                    self.used[run] = True
                self.visit(g, m)
                if run:
                    try:
                        _ = self.used.pop(run)
                    except:
                        pass
            _ = self.walk.pop()


def by_memory(m: Int, budget: Int):
    """Sizes along the always-origin history, merging by memory."""
    var g: Adj = [List[Int]()]
    for k in range(2, 6):
        var s = ByMemory(budget)
        s.walk.append(0)
        if m == 1:
            s.used["0,"] = True
        s.visit(g, m)
        var h = Adj()
        for _ in range(len(s.index)):
            h.append(List[Int]())
        for e in s.edges:
            h[e[0]].append(e[1])
            h[e[1]].append(e[0])
        print(
            "  by memory, m = ", m, ", G", k, ": nodes ", len(h), ", edges ", len(s.edges),
            "  [cut off]" if s.left <= 0 else "", sep="",
        )
        if s.left <= 0 or len(h) > 500:
            return
        g = h^


def main() raises:
    intervals(3, 5, 64, 1_000_000)
    intervals(4, 5, 64, 1_000_000)
    intervals(5, 4, 64, 1_000_000)
    compare(2, 6, 30, 3_000_000)
    var small = rooted_graphs(6)
    for m in range(3, 6):
        certify(m, small, "every rooted graph on <= 6 vertices")
    certify(4, rooted_graphs(7), "every rooted graph on <= 7 vertices")
    for k in range(4):
        certify(4, hubs(40, 14, k), "40 graphs with hubs")
        certify(5, hubs(20, 11, 10 + k), "20 graphs with hubs")
        certify(6, hubs(20, 9, 20 + k), "20 graphs with hubs")
    certify_intervals(rooted_graphs(7), "every rooted graph on <= 7 vertices")
    for k in range(4):
        certify_intervals(hubs(100, 14, k), "100 graphs with hubs")
    history(3)
    for m in range(1, 4):
        by_memory(m, 20_000_000)
