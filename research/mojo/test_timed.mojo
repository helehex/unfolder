"""Unfoldings with other clocks (docs/other-rules/clocks.md), against a plain second version
that lists every walk until its first repeat."""

from unfolding.graph import Graph, unfold
from unfolding.timed import (
    unfold_by, Timed, STEPS, FRACTION, ENDS, LEFT, BOTH, CYCLE, RULES,
)
from unfolding.timed_total import History, start, every_root, Union


def check(name: String, ok: Bool) raises:
    if not ok:
        raise Error("FAIL " + name)


def _gcd(a: Int, b: Int) -> Int:
    return a if b == 0 else _gcd(b, a % b)


def text(rule: Int, i: Int, length: Int, period: Int) -> String:
    """The clock's reading, written out apart from the code under test."""
    if rule == STEPS:
        return String(i)
    if rule == FRACTION:
        var c = _gcd(i, length)
        return String(i // c, "/", length // c)
    if rule == ENDS:
        return String("end") if i == length else String(i)
    if rule == LEFT:
        return String("-", length - i)
    if rule == BOTH:
        return String("0") if i == 0 else String(i, " of ", length)
    return String(i % period)


def same(rule: Int, g: Graph, r: Int, u: Timed, period: Int) raises:
    """Every walk from r grows by a stay or a step until it repeats."""
    var nodes = Dict[String, Bool]()
    var edges = Dict[String, Bool]()
    var walks: List[List[Int]] = [[r]]
    while len(walks):
        var walk = walks.pop()
        var steps: List[Int] = [walk[len(walk) - 1]]
        for w in g.adj[walk[len(walk) - 1]]:
            steps.append(w)
        for w in steps:
            var longer = walk.copy()
            var repeats = w in walk
            longer.append(w)
            if not repeats:
                walks.append(longer^)
                continue
            var length = len(longer) - 1
            var last = String(longer[0], "@", text(rule, 0, length, period))
            nodes[last] = True
            for i in range(1, length + 1):
                var next = String(longer[i], "@", text(rule, i, length, period))
                nodes[next] = True
                if next != last:
                    edges[last + " " + next] = True
                    edges[next + " " + last] = True
                last = next

    check("node count", len(nodes) == u.graph.size())
    var name = List[String]()
    for a in range(u.graph.size()):
        var t = u.clock[a].copy()
        var shown: String
        if rule == FRACTION:
            shown = String(t.a, "/", t.b)
        elif rule == ENDS and t.a > u.longest:
            shown = "end"
        elif rule == LEFT:
            shown = String("-", t.a)
        elif rule == BOTH and t.a > 0:
            shown = String(t.a, " of ", t.b)
        else:
            shown = String(t.a)
        name.append(String(u.vertex[a], "@", shown))
        check("node " + name[a], name[a] in nodes)
    var found = 0
    for a in range(u.graph.size()):
        for b in u.graph.adj[a]:
            check("edge", name[a] + " " + name[b] in edges)
            found += 1
    check("edge count", found == len(edges))


def longest_from(g: Graph, v: Int, mut used: List[Bool]) -> Int:
    """The longest path from v."""
    used[v] = True
    var best = 0
    for w in g.adj[v]:
        if not used[w]:
            best = max(best, 1 + longest_from(g, w, used))
    used[v] = False
    return best


def every_history() raises:
    """Unit time, every choice of roots to G5 (docs, "Every history")."""
    var level: List[History] = [start()]
    var union_sizes: List[Int] = [2, 6, 40, 2556]
    var union_edges: List[Int] = [1, 8, 126, 24576]
    var histories: List[Int] = [1, 2, 8, 108]
    var index = Dict[String, Int]()
    for k in range(4):
        var next = every_root(FRACTION, level)
        check("histories", len(next) == histories[k])
        var merged = Union(next, index)
        check(String("union nodes, G", k + 2), merged.size() == union_sizes[k])
        check(String("union edges, G", k + 2), len(merged.tail) == union_edges[k])
        # The longest path at least triples, less one, from the root used.
        var at = 0
        for h in level:
            for r in range(h.graph.size()):
                var used = List[Bool](length=h.graph.size(), fill=False)
                var before = longest_from(h.graph, r, used)
                if k < 3:
                    var after = List[Bool](length=next[at].graph.size(), fill=False)
                    check("fan", longest_from(next[at].graph, 0, after) >= 3 * before - 1)
                at += 1
        index = merged.index.copy()
        level = next^


def main() raises:
    every_history()
    # Each rule along 0^w, the root being the start of the longest lasso.
    var sizes: List[List[Int]] = [
        [2, 5, 12, 59],  # STEPS
        [2, 4, 14, 639],  # FRACTION
        [2, 4, 11, 103],  # ENDS
        [2, 5, 16, 98],  # LEFT
        [2, 5, 13, 80],  # BOTH
        [2, 4, 8, 16],  # CYCLE, period 2
    ]
    for rule in range(RULES):
        var g = Graph(1)
        var r = 0
        for k in range(4):
            var u = unfold_by(rule, g, r)
            check(String("size, rule ", rule, " G", k + 2), u.graph.size() == sizes[rule][k])
            same(rule, g, r, u, 2)
            if rule == STEPS:
                var alive = 0
                var standard_alive = 0
                var standard = unfold(g, r)
                for a in range(u.graph.size()):
                    alive += Int(u.alive[a])
                    standard_alive += Int(standard.alive[a])
                check("alive as in U", alive == standard_alive)
            if rule == STEPS:
                check("STEPS is U", u.graph.size() == unfold(g, r).graph.size())
            if rule == STEPS or rule == ENDS:
                check("the root gains one edge each time", len(u.graph.adj[u.root]) == k + 1)
            if rule == ENDS:
                var standard = unfold(g, r)
                var paths = 0
                for a in range(standard.graph.size()):
                    if standard.alive[a]:
                        paths += 1
                check("paths plus vertices", u.graph.size() == paths + g.size())
            if rule == FRACTION:
                # The times are the Farey sequence of the longest lasso's length.
                var farey = 1
                for q in range(1, u.longest + 1):
                    for p in range(1, q + 1):
                        if _gcd(p, q) == 1:
                            farey += 1
                var times = 1
                for a in range(1, u.graph.size()):
                    if u.clock[a].a * u.clock[a - 1].b != u.clock[a - 1].a * u.clock[a].b:
                        times += 1
                check("Farey times", times == farey)
            g = u.graph.copy()
            r = u.root

    # A clock with m readings multiplies the size by at most m. With two, a tree
    # stays a tree and doubles, whatever the root.
    for period in [1, 2, 3, 4]:
        var g = Graph(1)
        var r = 0
        for _ in range(4):
            var u = unfold_by(CYCLE, g, r, period)
            same(CYCLE, g, r, u, period)
            check("at most period times", u.graph.size() <= period * g.size())
            if period == 1:
                check("one reading freezes the graph", u.graph.size() == g.size())
            if period == 2:
                var ends = 0
                for a in range(u.graph.size()):
                    ends += len(u.graph.adj[a])
                check("doubles", u.graph.size() == 2 * g.size())
                check("tree", ends == 2 * (u.graph.size() - 1))
            g = u.graph.copy()
            r = g.size() - 1 if period == 2 else u.root
    print("timed unfoldings: ok")
