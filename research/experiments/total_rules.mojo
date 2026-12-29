"""The merged total unfolding of each rule (docs/other-rules/total-unfolding-rules.md).

One rule is one function (G, u) -> U(G, u). A rule's total unfolding is its set
of infinite walks. What is built here is their merge by label, as the union of
all histories on the causal clock: a jump from u starts U(G, u) one tick after u. From research/:

    mojo run -I mojo -I experiments experiments/total_rules.mojo

A graph is a list of out-neighbours with the root at 0, so an undirected edge is
listed at both ends. Depth is the distance from the root.
"""

from unfolding.graph import Graph, unfold as vertex_unfold, unfold_without_stays
from unfolding.total import Level, list_text, time
from unfolding.repeats import unfold as memory_unfold, BUDGET, TRAIL, Adj


comptime KEPT = 0
comptime VERTEX = 1
comptime EDGE = 2
comptime ARC = 3
comptime WINDOW3 = 4
comptime SHARED = 5
comptime LOOPS = 6
comptime NO_STAY = 7


def depths(g: Adj, r: Int) -> List[Int]:
    var d = List[Int](length=len(g), fill=-1)
    d[r] = 0
    var queue: List[Int] = [r]
    var i = 0
    while i < len(queue):
        var u = queue[i]
        i += 1
        for w in g[u]:
            if d[w] < 0:
                d[w] = d[u] + 1
                queue.append(w)
    return d^


def _directed(
    g: Adj, v: Int, d: Int, loops: Bool,
    mut first: List[Int], mut index: List[Int], mut out: Adj,
):
    """Arrows kept: paths and lassos along the arrows. With `loops`, a lasso
    also gets an arrow from the repeat back to the first visit."""
    var n = len(g)
    var ends = g[v].copy()
    ends.append(v)
    for w in ends:
        var a = index[d * n + v]
        var key = (d + 1) * n + w
        if index[key] < 0:
            index[key] = len(out)
            out.append(List[Int]())
        var b = index[key]
        if b not in out[a]:
            out[a].append(b)
        if first[w] >= 0:
            if loops:
                var back = index[first[w] * n + w]
                if back not in out[b]:
                    out[b].append(back)
        else:
            first[w] = d + 1
            _directed(g, w, d + 1, loops, first, index, out)
            first[w] = -1


def step(g: Adj, r: Int, rule: Int) raises -> Adj:
    """U(G, r) under `rule`, with its root at 0."""
    var n = len(g)
    if rule == KEPT or rule == LOOPS:
        var first = List[Int](length=n, fill=-1)
        var index = List[Int](length=(n + 1) * n, fill=-1)
        var out: Adj = [List[Int]()]
        first[r] = 0
        index[r] = 0
        _directed(g, r, 0, rule == LOOPS, first, index, out)
        return out^
    if rule == VERTEX or rule == NO_STAY:
        var h = Graph(n)
        for a in range(n):
            h.adj[a] = g[a].copy()
        var up = vertex_unfold(h, r) if rule == VERTEX else unfold_without_stays(h, r)
        return up.graph.adj.copy()
    if rule == SHARED:
        # only shortest walks go on: D(u) = {dist(u)}
        var dist = depths(g, r)
        var index = List[Int](length=(n + 2) * n, fill=-1)
        var out: Adj = [List[Int]()]
        index[r] = 0
        for d in range(n):
            for u in range(n):
                if dist[u] != d:
                    continue
                var near = g[u].copy()
                near.append(u)
                for w in near:
                    var key = (d + 1) * n + w
                    if index[key] < 0:
                        index[key] = len(out)
                        out.append(List[Int]())
                    var a = index[d * n + u]
                    out[a].append(index[key])
                    out[index[key]].append(a)
        return out^
    var memory = TRAIL if rule == EDGE else (2 if rule == ARC else 3)
    var next = memory_unfold(g, r, memory)
    if next.steps >= BUDGET:
        raise Error("search budget")
    # memory_unfold numbers by depth, then vertex: the root (r, 0) is node 0
    return next.graph.copy()


def _grow(
    mut levels: List[Level], k: Int, g: Adj, words: List[List[Int]],
    rule: Int, mut done: Dict[String, Bool],
) raises:
    var here = List[Int]()
    for word in words:
        here.append(levels[k].node(word))
    for a in range(len(g)):
        for b in g[a]:
            # one tick down the graph, or an arrow that closes a loop, which
            # goes back up (only the loop-closing rule has those)
            if time(words[a]) + 1 == time(words[b]) or (
                rule == LOOPS and time(words[b]) < time(words[a])
            ):
                levels[k].arrow(here[a], here[b])
    if k + 1 == len(levels):
        return
    for u in range(len(g)):
        var t = time(words[u]) + 1
        var target = words[u].copy()
        target.append(t)
        levels[k].jump(here[u], levels[k + 1].node(target))
        var up = step(g, u, rule)
        var depth = depths(up, 0)
        # node (v, d) of U(G, u) is named after v; find v again from the names
        var next = List[List[Int]]()
        var vertex = vertices(g, u, up, rule)
        for x in range(len(up)):
            var word = words[vertex[x]].copy()
            word.append(t + depth[x])
            next.append(word^)
        var seen = String(k + 1)
        for x in range(len(up)):
            seen += list_text(next[x])
            for y in up[x]:
                seen += String(" ", y)
        if seen not in done:
            done[seen] = True
            _grow(levels, k + 1, up, next, rule, done)


def vertices(g: Adj, r: Int, up: Adj, rule: Int) raises -> List[Int]:
    """The vertex under each node of up = step(g, r, rule): node 0 lies over r,
    and `step` numbers the nodes as the two functions below do."""
    var n = len(g)
    if rule == KEPT or rule == LOOPS:
        # the order in which _directed first meets each (vertex, depth)
        var first = List[Int](length=n, fill=-1)
        var index = List[Int](length=(n + 1) * n, fill=-1)
        var out: Adj = [List[Int]()]
        first[r] = 0
        index[r] = 0
        _directed(g, r, 0, rule == LOOPS, first, index, out)
        var v = List[Int](length=len(out), fill=r)
        for i in range(len(index)):
            if index[i] >= 0:
                v[index[i]] = i % n
        return v^
    if rule == VERTEX or rule == NO_STAY:
        var h = Graph(n)
        for a in range(n):
            h.adj[a] = g[a].copy()
        var u = vertex_unfold(h, r) if rule == VERTEX else unfold_without_stays(h, r)
        return u.vertex.copy()
    if rule == SHARED:
        var dist = depths(g, r)
        var v: List[Int] = [r]
        var met = Dict[Int, Bool]()
        for d in range(n):
            for u in range(n):
                if dist[u] != d:
                    continue
                var near = g[u].copy()
                near.append(u)
                for w in near:
                    var key = (d + 1) * n + w
                    if key not in met:
                        met[key] = True
                        v.append(w)
        return v^
    var memory = TRAIL if rule == EDGE else (2 if rule == ARC else 3)
    return memory_unfold(g, r, memory).vertex.copy()


def total(rule: Int, length: Int) raises -> List[Level]:
    """Names of length 0 .. length, from one vertex."""
    var levels = List[Level]()
    for _ in range(length + 1):
        levels.append(Level())
    var done = Dict[String, Bool]()
    var words: List[List[Int]] = [List[Int]()]
    var point: Adj = [List[Int]()]
    _grow(levels, 0, point, words, rule, done)
    return levels^


def total_no_stay(length: Int) raises -> List[Level]:
    """The rule without stays can do nothing with one vertex, so it starts from
    the edge [1] - [2] of the current rule's total unfolding."""
    var levels = List[Level]()
    for _ in range(length + 1):
        levels.append(Level())
    var done = Dict[String, Bool]()
    var words: List[List[Int]] = [List[Int](), List[Int]()]
    words[0].append(1)
    words[1].append(2)
    var edge: Adj = [List[Int](), List[Int]()]
    edge[0].append(1)
    edge[1].append(0)
    _grow(levels, 1, edge, words, NO_STAY, done)
    return levels^


def inside(small: List[Level], big: List[Level]) raises -> Bool:
    """Every name and arrow of `small` is one of `big`."""
    for k in range(min(len(small), len(big))):
        for w in small[k].words:
            if list_text(w) not in big[k].index:
                return False
        for e in range(len(small[k].tail)):
            var a = big[k].find(small[k].words[small[k].tail[e]])
            var b = big[k].find(small[k].words[small[k].head[e]])
            if String("a", a, " ", b) not in big[k].seen:
                return False
    return True


def by_time(levels: List[Level], k: Int) -> List[Int]:
    var count = List[Int]()
    for w in levels[k].words:
        while len(count) <= time(w):
            count.append(0)
        count[time(w)] += 1
    return count^


def kept_walks(n: Int) -> List[Int]:
    """Walks of 0..n steps under arrows kept. The state is the order j of the
    binomial subtree below the walk: a child (0 .. j-1) or a jump (j+1)."""
    var at = List[Int](length=n + 2, fill=0)
    at[0] = 1
    var out: List[Int] = [1]
    for _ in range(n):
        var next = List[Int](length=n + 2, fill=0)
        for j in range(n + 1):
            if at[j]:
                for i in range(j):
                    next[i] += at[j]
                next[j + 1] += at[j]
        at = next^
        var sum = 0
        for c in at:
            sum += c
        out.append(sum)
    return out^


def show(name: String, rule: Int, length: Int) raises:
    var levels = total(rule, length)
    var line = String(name, ": nodes by name length")
    for k in range(length + 1):
        line += String(" ", levels[k].size())
    line += "; arrows"
    for k in range(length + 1):
        line += String(" ", len(levels[k].tail))
    print(line)


def main() raises:
    show("arrows kept", KEPT, 6)
    show("vertex (current)", VERTEX, 3)
    show("repeated edge", EDGE, 2)
    show("repeated directed edge", ARC, 2)
    show("repeated run of 3", WINDOW3, 2)
    show("one shared memory", SHARED, 4)
    show("loops closed", LOOPS, 5)

    var stayless = total_no_stay(3)
    print("no stays, from an edge: names by length", stayless[1].size(), stayless[2].size(), stayless[3].size())

    # more walks give a larger total unfolding
    var vertex = total(VERTEX, 3)
    if not inside(total(KEPT, 3), total(LOOPS, 3)):
        raise Error("kept not inside loops closed")
    if not (inside(total(KEPT, 3), vertex) and inside(stayless, vertex)):
        raise Error("not inside the current rule")
    var edge = total(EDGE, 2)
    var arc = total(ARC, 2)
    if not (inside(total(VERTEX, 2), edge) and inside(edge, arc) and inside(arc, total(WINDOW3, 2))):
        raise Error("not nested")
    print("nested: kept, no stays in vertex in edge in directed edge in window 3")

    # arrows kept: every word with increments 1 or 2, so Fibonacci by time
    var kept = total(KEPT, 8)
    var times = List[Int](length=17, fill=0)
    for k in range(9):
        if kept[k].size() != 1 << k:
            raise Error("kept: not 2^k names")
        for w in kept[k].words:
            var last = 0
            for t in w:
                if t - last < 1 or t - last > 2:
                    raise Error("kept: increment")
                last = t
            times[last] += 1
    var line = String("arrows kept, names at time 0..8:")
    for t in range(9):
        line += String(" ", times[t])
    print(line)
    line = "arrows kept, walks of 0..10 steps:"
    for c in kept_walks(10):
        line += String(" ", c)
    print(line)
