"""Does the column-level pattern of G6 of 0^w hold on other histories? (docs/paths/window.md).

    mojo run -I mojo experiments/level_pattern.mojo FIRST STEP SECONDS MOST [SEED]     (from research/)

The histories are (G5, r5), G5 up to isomorphism and r5 up to symmetry, so G6 = U(G5, r5); the
next root r6 is the copy of r5. Every FIRST + i STEP of them with at most MOST nodes in G6
is searched (or, when files of saved searches follow SEED, read from their D lines) for long paths for SECONDS (lower bounds only, found by explicit paths).
"""

from std.sys import argv
from std.time import perf_counter_ns

from unfolding.graph import Graph, Unfolding, path_lengths, unfold
from unfolding.symmetry import isomorphic, vertex_orbits
from unfolding.lengths import LengthSets, compose
from unfolding.witness import Search
from unfolding.levels import own_depths


@fieldwise_init
struct Fifth(Copyable, Movable):
    """A fifth graph with the flags of its live nodes."""

    var graph: Graph
    var live: List[Bool]


def fifth_graphs() raises -> List[Fifth]:
    """Every G5 up to isomorphism (of the first construction met)."""
    var level = List[Graph]()
    level.append(Graph(1))
    var live = List[List[Bool]]()
    live.append([True])
    for _ in range(4):
        var next = List[Graph]()
        var flags = List[List[Bool]]()
        for g in level:
            for r in vertex_orbits(g):
                var u = unfold(g, r)
                var new = True
                for other in next:
                    if other.size() == u.graph.size() and isomorphic(other, u.graph):
                        new = False
                        break
                if new:
                    next.append(u.graph.copy())
                    flags.append(u.alive.copy())
        level = next^
        live = flags^
    var out = List[Fifth]()
    for i in range(len(level)):
        out.append(Fifth(level[i].copy(), live[i].copy()))
    return out^


def distances(g: Graph, r: Int) -> List[Int]:
    var dist = List[Int](length=g.size(), fill=-1)
    dist[r] = 0
    var queue: List[Int] = [r]
    var head = 0
    while head < len(queue):
        var u = queue[head]
        head += 1
        for w in g.adj[u]:
            if dist[w] < 0:
                dist[w] = dist[u] + 1
                queue.append(w)
    return dist^


def long_paths(g: Graph, r: Int, seconds: Float64, seed: Int) raises -> List[Int]:
    """A lower bound on the longest path from r to every vertex."""
    var search = Search(g.copy(), r, seed)
    var dist = distances(g, r)
    var n = g.size()
    var start = perf_counter_ns()
    var budget = Int(seconds * 1e9)
    var round = 0
    while perf_counter_ns() - start < budget // 3:
        if round % 8 == 0:
            search.walk(r, dist, 20_000, round // 8 % 3)
        elif round % 8 == 4:
            var keep = 1 + search.rng.below(len(search.best))
            var best = search.best.copy()
            search.load(best, keep)
        var span = 4 << search.rng.below(7)
        search.run(20_000, span, 4 * span)
        round += 1
    var turn = 0
    while perf_counter_ns() - start < budget:
        var v = search.rng.below(n)
        var from_v = v
        if turn % 2 == 0:
            from_v = g.adj[v][search.rng.below(len(g.adj[v]))]
        var path = search.ends[from_v].copy()
        if turn % 3 == 0:
            path = search.best.copy()
        elif turn % 3 == 1:
            path = search.ends[search.rng.below(n)].copy()
        if path:
            search.load(path, len(path))
            var span = 4 << search.rng.below(6)
            search.run(4_000, span, 4 * span, False)
        turn += 1
    compose(g, r, search.found, 16)
    var out = List[Int]()
    for v in range(n):
        out.append(search.found.largest(v))
    return out^


def longest_of(longest: List[Int]) -> Int:
    var top = 0
    for l in longest:
        top = max(top, l)
    return top


struct Report(Movable):
    var own: Int
    var off: Int
    var deepest_off: Int
    var stay_bad: Int
    var dead: Int
    var dead_bad: Int
    var live: String
    var spread_live: Int
    var spread_all: Int
    var columns: Int
    var at_parity: Int
    var live_columns: Int
    var cut_off: Int

    def __init__(out self):
        self.own = 0
        self.off = 0
        self.deepest_off = 0
        self.stay_bad = 0
        self.dead = 0
        self.dead_bad = 0
        self.live = ""
        self.spread_live = 0
        self.spread_all = 0
        self.columns = 0
        self.at_parity = 0
        self.live_columns = 0
        self.cut_off = 0


def examine(five: Fifth, r5: Int, six: Unfolding, longest: List[Int], r6: Int) raises -> Report:
    ref g = five.graph
    var own = path_lengths(g, r5)
    var at = Dict[Int, Int]()  # node of G6 at (u, d)
    for i in range(six.graph.size()):
        at[six.depth[i] * g.size() + six.vertex[i]] = i
    var out = Report()
    var level = List[Int](length=g.size(), fill=-1)
    for u in range(g.size()):
        var depths = own_depths(own[u])
        var count = Dict[Int, Int]()
        var most = 0
        for d in depths:
            var node = at.get(d * g.size() + u, -1)
            var l = longest[node]
            count[l] = count.get(l, 0) + 1
            if count[l] > most:
                most = count[l]
                level[u] = l
            var leaf = at.get((d + 1) * g.size() + u, -1)
            if leaf != r6 and node != r6 and longest[leaf] != l + 1:
                out.stay_bad += 1
        for d in depths:
            var l = longest[at.get(d * g.size() + u, -1)]
            if u != r5:
                out.own += 1
                if l != level[u]:
                    out.off += 1
                    out.deepest_off = max(out.deepest_off, min(d - depths[0], depths[len(depths) - 1] - d))
    var dist = distances(g, r5)
    var by_distance = Dict[Int, Dict[Int, Int]]()
    for u in range(g.size()):
        if u == r5:
            continue
        if five.live[u]:
            if dist[u] not in by_distance:
                by_distance[dist[u]] = Dict[Int, Int]()
            by_distance[dist[u]][level[u]] = by_distance[dist[u]].get(level[u], 0) + 1
        else:
            var around = -1
            for w in g.adj[u]:
                if w != r5:
                    around = max(around, level[w])
            if around >= 0:
                out.dead += 1
                if level[u] != around + 1:
                    out.dead_bad += 1
    var low = [1 << 30, 1 << 30]
    var high = [0, 0]
    var common = [Dict[Int, Int](), Dict[Int, Int]()]
    for u in range(g.size()):
        if u == r5:
            continue
        # a column behind a cut near the root has a short level and says nothing about the core
        if 2 * level[u] < longest_of(longest):
            out.cut_off += 1
            continue
        low[1] = min(low[1], level[u])
        high[1] = max(high[1], level[u])
        if five.live[u]:
            out.live_columns += 1
            low[0] = min(low[0], level[u])
            high[0] = max(high[0], level[u])
            var p = dist[u] % 2
            common[p][level[u]] = common[p].get(level[u], 0) + 1
    out.spread_live = high[0] - low[0]
    out.spread_all = high[1] - low[1]
    for p in range(2):
        var most = 0
        for item in common[p].items():
            most = max(most, item.value)
        out.at_parity += most
    for e in range(1, g.size()):
        if e in by_distance:
            out.live += " " + String(e) + ":"
            for item in by_distance[e].items():
                out.live += String(item.key) + "x" + String(item.value) + ","
    return out^


def main() raises:
    var args = argv()
    var first = atol(args[1])
    var step = atol(args[2])
    var seconds = atof(args[3])
    var most = atol(args[4])
    var seed = atol(args[5]) if len(args) > 5 else 1

    var saved = Dict[Int, List[Int]]()
    for k in range(6, len(args)):
        with open(String(args[k]), "r") as f:
            for line in f.read().split("\n"):
                if line.startswith("D "):
                    var parts = line.split(" ")
                    var row = List[Int]()
                    for i in range(2, len(parts)):
                        row.append(atol(parts[i]))
                    var key = atol(parts[1])
                    if key in saved:  # keep the longer of two searches at every node
                        for i in range(len(row)):
                            row[i] = max(row[i], saved[key][i])
                    saved[key] = row^

    var graphs = fifth_graphs()
    var index = 0
    for i in range(len(graphs)):
        for r5 in vertex_orbits(graphs[i].graph):
            index += 1
            if (index - 1 - first) % step or index - 1 < first:
                continue
            var six = unfold(graphs[i].graph, r5)
            var n = six.graph.size()
            if n > most:
                continue
            var r6 = -1
            for v in range(n):
                if six.vertex[v] == r5 and six.depth[v] == 0:
                    r6 = v
            if seconds == 0:
                print("H", index - 1, "G5", graphs[i].graph.size(), "G6", n)
                continue
            var longest: List[Int]
            if len(args) > 6:
                if index - 1 not in saved:
                    continue
                longest = saved[index - 1].copy()
            else:
                longest = long_paths(six.graph, r6, seconds, seed)
            var top = 0
            var total = 0
            for l in longest:
                top = max(top, l)
                total += l
            if len(args) <= 6:
                var dump = String("D ") + String(index - 1)
                for l in longest:
                    dump += " " + String(l)
                print(dump)
            var rep = examine(graphs[i], r5, six, longest, r6)
            print("H", index - 1, "G5", graphs[i].graph.size(), "G6", n, "top", top, "sum", total,
                  "off", rep.off, "/", rep.own, "deep", rep.deepest_off, "stay_bad", rep.stay_bad,
                  "dead_bad", rep.dead_bad, "/", rep.dead, "parity", rep.at_parity, "/", rep.live_columns,
                  "spread", rep.spread_live, rep.spread_all, "cut_off", rep.cut_off, "live", rep.live, flush=True)
