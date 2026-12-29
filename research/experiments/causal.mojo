"""Causal structure, birth order and edge signatures (../docs/rule/causal.md).

Run from research/: mojo run -I mojo experiments/causal.mojo
A few seconds. Tested with Mojo 1.3.0.
"""

from unfolding.history import Step, next_step
from unfolding.symmetry import symmetry, lift_generators


# ---------------------------------------------------------------- 1. the clock


def _heights(
    adj: List[List[Int]], v: Int, d: Int, time: Int, below: List[Int],
    mut used: List[Bool], mut best: List[List[Int]],
):
    """A walk grows one step per tick, once its next vertex exists: the walk to
    v of length d is done at `time`. Keeps the earliest time of each node."""
    best[v][d + 1] = min(best[v][d + 1], 1 + max(time, below[v]))
    for x in adj[v]:
        var then = 1 + max(time, below[x])
        best[x][d + 1] = min(best[x][d + 1], then)
        if not used[x]:
            used[x] = True
            _heights(adj, x, d + 1, then, below, used, best)
            used[x] = False


def check_clock(
    g: Step, below: List[Int], root: Int, offset: Int, mut bad: Int
) -> List[Int]:
    """Heights of the nodes of U(g, root): a node needs one walk, not all of them. `below` holds the heights in g.
    Compares each with depth + offset."""
    var n = g.size()
    var graph = g.graph()
    var best = List[List[Int]]()
    for _ in range(n):
        best.append(List[Int](length=n + 1, fill=1 << 30))
    best[root][0] = 1 + below[root]
    var used = List[Bool](length=n, fill=False)
    used[root] = True
    _heights(graph.adj, root, 0, 1 + below[root], below, used, best)
    var next = next_step(g, root)
    var out = List[Int]()
    for i in range(next.size()):
        var h = best[next.column[i]][next.depth[i]]
        out.append(h)
        if h != next.depth[i] + offset:
            bad += 1
    return out^


def check_heights(g: Step, height: List[Int], root: Int, next: Step, mut bad: Int) -> List[Int]:
    """The number of even gaps d' + delta + 1 - d along each word of `next`.
    Every birth arrow must raise it by one."""
    var out = List[Int]()
    for i in range(next.size()):
        var v = next.column[i]
        var gap = next.depth[i] + g.depth[root] + 1 - g.depth[v]
        out.append(height[v] + (1 if gap % 2 == 0 else 0))
        if gap < 1:
            bad += 1
    for e in range(len(next.tail)):
        if out[next.head[e]] != out[next.tail[e]] + 1:
            bad += 1
    return out^


def clock(
    g: Step, below: List[Int], height: List[Int], offset: Int, level: Int, last: Int,
    mut count: Int, mut bad: Int,
):
    """Every choice of roots up to graph number `last`."""
    if level == last:
        return
    for root in range(g.size()):
        # h(r, 0) = h(r) + 1, so the next offset is h(r) + 1.
        var next_offset = offset + g.depth[root] + 1 if level > 1 else 1
        var h = check_clock(g, below, root, next_offset, bad)
        count += 1
        var next = next_step(g, root)
        var up = check_heights(g, height, root, next, bad)
        clock(next, h, up, next_offset, level + 1, last, count, bad)


# ------------------------------------------------- 2. counting by causal time


struct Ball(Copyable, Movable):
    var adj: List[List[Int]]
    var depth: List[Int]

    def __init__(out self):
        self.adj = [List[Int]()]
        self.depth = [0]


def _reach(b: Ball, v: Int, d: Int, limit: Int, mut used: List[Bool], mut seen: List[Bool], width: Int, mut steps: Int):
    seen[v * width + d] = True
    steps += 1
    if d == limit or steps > 400_000_000:
        return
    for w in b.adj[v]:
        if not used[w]:
            used[w] = True
            _reach(b, w, d + 1, limit, used, seen, width, steps)
            used[w] = False


def next_ball(b: Ball, radius: Int, mut steps: Int) -> Ball:
    """B_radius(U(G, origin)) from B_(radius-1)(G). Paths of length < radius
    from the origin stay within distance radius - 1, and depth is distance."""
    var n = len(b.adj)
    var width = radius + 1
    var seen = List[Bool](length=n * width, fill=False)
    var used = List[Bool](length=n, fill=False)
    used[0] = True
    if radius > 0:
        _reach(b, 0, 0, radius - 1, used, seen, width, steps)
    var present = List[Bool](length=n * width, fill=False)
    present[0] = True
    for u in range(n):
        for d in range(radius):
            if seen[u * width + d]:
                present[u * width + d + 1] = True
                for w in b.adj[u]:
                    present[w * width + d + 1] = True
    var index = List[Int](length=n * width, fill=-1)
    var out = Ball()
    out.adj = List[List[Int]]()
    out.depth = List[Int]()
    for d in range(width):
        for v in range(n):
            if present[v * width + d]:
                index[v * width + d] = len(out.depth)
                out.depth.append(d)
                out.adj.append(List[Int]())
    for u in range(n):
        for d in range(radius):
            if seen[u * width + d]:
                var a = index[u * width + d]
                var c = index[u * width + d + 1]
                out.adj[a].append(c)
                out.adj[c].append(a)
                for w in b.adj[u]:
                    c = index[w * width + d + 1]
                    out.adj[a].append(c)
                    out.adj[c].append(a)
    return out^


def causal_time(last: Int):
    """Count e(t) = nodes of all graphs of the always-origin history at height t: the nodes
    of G_L at depth t - L + 1, over L = 1 .. t + 1."""
    var events = List[Int](length=last + 1, fill=0)
    var ball = Ball()  # B_last(G1)
    var steps = 0
    for level in range(1, last + 2):
        var radius = last - level + 1
        if level > 1:
            ball = next_ball(ball, radius, steps)
        if steps > 400_000_000 or len(ball.depth) > 3_000_000:
            print("  stopped: over the work limit at level", level)
            return
        for i in range(len(ball.depth)):
            events[ball.depth[i] + level - 1] += 1
    var line = String("  e(t), t = 0..", last, ":")
    var total = 0
    for t in range(last + 1):
        line += " " + String(events[t])
        total += events[t]
    print(line)
    print("  events up to t =", last, ":", total)


# -------------------------------------------------- 3. signatures and birth


def signatures(g: Step, name: String):
    """Sign patterns after the birth level, birth arrow taken as "+"."""
    var k = len(g.words[0])
    var seen = Dict[Int, Int]()
    var flips = List[Int](length=k, fill=0)
    var against = 0
    for e in range(len(g.tail)):
        var j = g.common(e)
        var a = g.words[g.tail[e]].copy()
        var b = g.words[g.head[e]].copy()
        var code = 1
        var changes = 0
        var last = 1
        for i in range(j, k):
            var s = b[i] - a[i]
            code = 2 * code + (1 if s > 0 else 0)
            if s != last:
                changes += 1
            last = s
        seen[code] = seen.get(code, 0) + 1
        flips[changes] += 1
        if last < 0:
            against += 1
    var possible = 0
    for j in range(1, k):
        possible += 1 << (k - 1 - j)
    var line = String(
        "  ", name, " G", k, ": ", len(g.tail), " edges, ", len(seen), " of ",
        possible, " patterns; birth against causal on ", against, "; edges by number of reversals:",
    )
    for i in range(k - 1):
        line += " " + String(flips[i])
    print(line)


def longest_birth_path(g: Step):
    var n = g.size()
    var succ = List[List[Int]]()
    for _ in range(n):
        succ.append(List[Int]())
    for e in range(len(g.tail)):
        succ[g.tail[e]].append(g.head[e])
    var order = List[Int]()
    for v in range(n):
        var p = len(order)
        order.append(v)
        while p > 0 and _lex(g.words[v], g.words[order[p - 1]]):
            order[p] = order[p - 1]
            p -= 1
        order[p] = v
    var longest = List[Int](length=n, fill=0)
    var top = 0
    for v in order:
        for w in succ[v]:
            longest[w] = max(longest[w], longest[v] + 1)
        top = max(top, longest[v])
    var deepest = 0
    for d in g.depth:
        deepest = max(deepest, d)
    print(
        "  G" + String(len(g.words[0])) + ": longest birth path", top,
        "; deepest node", deepest,
    )


def _lex(a: List[Int], b: List[Int]) -> Bool:
    for i in range(len(a)):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def intrinsic(g: Step) raises -> Int:
    """Number of generators of Aut(G, origin) that reverse some birth arrow."""
    var n = g.size()
    var colours = List[Int](length=n, fill=0)
    colours[0] = 1
    var gens = lift_generators(symmetry(g.graph(), colours))
    var broken = 0
    for p in gens:
        for e in range(len(g.tail)):
            if _lex(g.words[p[g.head[e]]], g.words[p[g.tail[e]]]):
                broken += 1
                break
    print("  G" + String(len(g.words[0])) + ":", len(gens), "generators,", broken, "reverse a birth arrow")
    return broken


# --------------------------------------- 4. walks that respect some signatures


def _limited(
    g: Step, succ: List[List[Int]], label: List[List[Int]], v: Int, d: Int,
    mut used: List[Bool], mut seen: List[List[Bool]], mut steps: Int,
):
    seen[v][d] = True
    steps += 1
    if steps > 100_000_000:
        return
    for i in range(len(succ[v])):
        var w = succ[v][i]
        if label[v][i] and not used[w]:
            used[w] = True
            _limited(g, succ, label, w, d + 1, used, seen, steps)
            used[w] = False


def restricted(rule: Int, m: Int, last: Int):
    """Always-origin history where an edge can be walked against its birth arrow only
    if it is young (rule 0: age < m) or old (rule 1: born in G2 .. G(m+1))."""
    # The graph as a Step, so words, depths and birth arrows come with it.
    var g = Step()
    var line = String("  rule ", "young" if rule == 0 else "old", " m=", m, ":")
    for level in range(1, last):
        var n = g.size()
        var out = List[List[Int]]()
        var ok = List[List[Int]]()
        for _ in range(n):
            out.append(List[Int]())
            ok.append(List[Int]())
        for e in range(len(g.tail)):
            var born = g.common(e) + 1
            var two_way = (level - born < m) if rule == 0 else (born <= m + 1)
            out[g.tail[e]].append(g.head[e])
            ok[g.tail[e]].append(1)
            out[g.head[e]].append(g.tail[e])
            ok[g.head[e]].append(1 if two_way else 0)
        var seen = List[List[Bool]]()
        for _ in range(n):
            seen.append(List[Bool](length=n, fill=False))
        var used = List[Bool](length=n, fill=False)
        used[0] = True
        var steps = 0
        _limited(g, out, ok, 0, 0, used, seen, steps)
        if steps > 100_000_000:
            line += " (work limit)"
            break
        # U: the nodes and edges come from the sets of lengths; stays and lifts
        # use every edge of g, whichever way a walk may cross it.
        var next = _from_lengths(g, out, ok, seen)
        g = next^
        line += " " + String(g.size())
        if g.size() > 3000:
            break
    print(line)


def _from_lengths(
    g: Step, succ: List[List[Int]], ok: List[List[Int]], seen: List[List[Bool]]
) -> Step:
    """The unfolding of g given D. The last step of a walk obeys the same rule
    as the others."""
    var n = g.size()
    var next = List[List[Int]]()
    for u in range(n):
        next.append(List[Int]())
        for i in range(len(succ[u])):
            if ok[u][i]:
                next[u].append(succ[u][i])
    var present = List[Bool](length=(n + 1) * n, fill=False)
    present[0] = True
    for u in range(n):
        for d in range(n):
            if seen[u][d]:
                present[(d + 1) * n + u] = True
                for w in next[u]:
                    present[(d + 1) * n + w] = True
    var index = List[Int](length=(n + 1) * n, fill=-1)
    var s = Step()
    s.words = List[List[Int]]()
    s.names = List[String]()
    s.column = List[Int]()
    s.depth = List[Int]()
    s.copied = List[Bool]()
    s.alive = List[Bool]()
    for d in range(n + 1):
        for v in range(n):
            if present[d * n + v]:
                index[d * n + v] = s.size()
                var word = g.words[v].copy()
                word.append(d)
                s.words.append(word^)
                s.names.append("")
                s.column.append(v)
                s.depth.append(d)
                s.copied.append(False)
                s.alive.append(True)
    for u in range(n):
        for d in range(n):
            if seen[u][d]:
                var targets = next[u].copy()
                targets.append(u)
                for w in targets:
                    var a = index[d * n + u]
                    var b = index[(d + 1) * n + w]
                    if _lex(s.words[a], s.words[b]):
                        s.tail.append(a)
                        s.head.append(b)
                    else:
                        s.tail.append(b)
                        s.head.append(a)
    return s^


def main() raises:
    print("1. heights under or-causality equal depth + sum over the roots of (depth + 1)")
    var count = 0
    var bad = 0
    clock(Step(), [0], [0], 0, 1, 5, count, bad)
    print("  every history to G5:", count, "unfoldings,", bad, "nodes or edges off the formulas")
    for one in range(2):
        var g = Step()
        var h: List[Int] = [0]
        var up: List[Int] = [0]
        var offset = 0
        var root = 0
        bad = 0
        for level in range(1, 6):
            offset = offset + g.depth[root] + 1 if level > 1 else 1
            h = check_clock(g, h, root, offset, bad)
            var next = next_step(g, root)
            up = check_heights(g, up, root, next, bad)
            g = next^
            if one:
                # 01^w: the stay leaf on the origin, the node right after it.
                for v in range(g.size()):
                    if g.column[v] == root and g.depth[v] == 1:
                        root = v
                        break
        print("  G6 of", "01^w" if one else "0^w", ":", bad, "nodes or edges off the formulas")

    print("2. nodes by causal time, always-origin history")
    causal_time(16)

    print("3. signatures")
    var zero = List[Step]()
    var one = List[Step]()
    zero.append(Step())
    one.append(Step())
    var root = 0
    for level in range(1, 6):
        zero.append(next_step(zero[level - 1], 0))
        one.append(next_step(one[level - 1], root))
        for v in range(one[level].size()):
            if one[level].column[v] == root and one[level].depth[v] == 1:
                root = v
                break
    for k in range(2, 6):
        signatures(zero[k], "0^w ")
        signatures(one[k], "01^w")
    print("birth arrows: longest paths, 0^w")
    for k in range(1, 6):
        longest_birth_path(zero[k])
    print("birth arrows: kept by automorphisms? 0^w, then 01^w")
    for k in range(1, 6):
        _ = intrinsic(zero[k])
    for k in range(1, 6):
        _ = intrinsic(one[k])

    print("4. against birth arrows only on some edges: nodes of G2, G3, ...")
    for m in range(5):
        restricted(0, m, 10 if m < 3 else 7)
    for m in range(1, 5):
        restricted(1, m, 7)
