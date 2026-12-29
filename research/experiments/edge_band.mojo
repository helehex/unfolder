"""Longest walks under the repeated edge rule, away from the two ends of a graph.

See docs/hardness/edge-rule.md. From research/, about two minutes:

    mojo run -I mojo -I experiments experiments/edge_band.mojo

1. An exact check of the band theorem on small ragged prisms, by dynamic
   programming over the levels.
2. G5 of the always-origin history, built from walks found on G4: it certifies the
   band, its size, and the hypothesis of the theorem, and measures sample ends.
"""

from std.random import random_ui64, seed

from unfolding.repeats import unfold, distances, edges, Adj, TRAIL


# ------------------------------------------------ 1. exact values on small prisms


struct Prism(Movable):
    """Vertex (v, h) for low[v] <= h <= high[v], edges (v, h) - (w, h + 1) for w
    in N[v]. The loops of the rule are not edges here: a walk takes the loop of
    every vertex it visits."""

    var n: Int
    var near: List[List[Int]]
    var low: List[Int]
    var high: List[Int]

    def __init__(out self, g: Adj, var low: List[Int], var high: List[Int]):
        self.n = len(g)
        self.near = List[List[Int]]()
        for v in range(self.n):
            var row = g[v].copy()
            row.append(v)
            self.near.append(row^)
        self.low = low^
        self.high = high^

    def has(self, v: Int, h: Int) -> Bool:
        return self.low[v] <= h and h <= self.high[v]


def find(mut parent: List[Int], x: Int) -> Int:
    var y = x
    while parent[y] != y:
        parent[y] = parent[parent[y]]
        y = parent[y]
    return y


def longest(p: Prism, top: Int, end: Int, end_level: Int) raises -> Int:
    """The most edges plus visited vertices of a connected edge set that holds
    (0, 0) and the end, with odd degree exactly at those two: the longest walk.

    Level by level. The state after level h is, for each vertex of the level, its
    component (0 if unused) and its parity, and whether a component has closed."""
    var n = p.n
    var states: Dict[String, Int]
    var labels = List[List[Int]]()
    var parity = List[List[Int]]()
    var closed = List[Bool]()
    var score = List[Int]()
    # before level 0: nothing is used
    labels.append(List[Int](length=n, fill=0))
    parity.append(List[Int](length=n, fill=0))
    closed.append(False)
    score.append(0)

    # level -1 has no vertex, so the first step only places level 0
    for h in range(-1, top + 1):
        var from_v = List[Int]()
        var to_w = List[Int]()
        if h >= 0 and h < top:
            for v in range(n):
                for w in p.near[v]:
                    if p.has(v, h) and p.has(w, h + 1):
                        from_v.append(v)
                        to_w.append(w)
        states = Dict[String, Int]()
        var new_labels = List[List[Int]]()
        var new_parity = List[List[Int]]()
        var new_closed = List[Bool]()
        var new_score = List[Int]()
        for s in range(len(score)):
            for mask in range(1 << len(from_v)):
                # union-find over the old level (0..n-1) and the new one (n..2n-1)
                var parent = List[Int](length=2 * n, fill=0)
                for i in range(2 * n):
                    parent[i] = i
                for v in range(n):
                    for w in range(v):
                        if labels[s][v] != 0 and labels[s][v] == labels[s][w]:
                            parent[find(parent, v)] = find(parent, w)
                var degree = List[Int](length=2 * n, fill=0)
                for v in range(n):
                    degree[v] = parity[s][v]
                var used = List[Bool](length=2 * n, fill=False)
                for v in range(n):
                    used[v] = labels[s][v] != 0
                var count = 0
                for i in range(len(from_v)):
                    if mask >> i & 1:
                        var a = from_v[i]
                        var b = n + to_w[i]
                        degree[a] += 1
                        degree[b] += 1
                        used[a] = True
                        used[b] = True
                        parent[find(parent, a)] = find(parent, b)
                        count += 1
                # the old level is now complete: check parities
                var fine = True
                var visited = 0
                for v in range(n):
                    var here = h >= 0 and p.has(v, h)
                    var terminal = 0
                    if here and h == 0 and v == 0:
                        terminal += 1
                    if here and h == end_level and v == end:
                        terminal += 1
                    if (degree[v] + terminal) % 2 != 0:
                        fine = False
                    if terminal > 0 and not used[v]:
                        fine = False
                    if used[v]:
                        visited += 1
                if not fine:
                    continue
                # components that end at this level
                var shut = closed[s]
                var alive = List[Bool](length=2 * n, fill=False)
                for w in range(n):
                    if used[n + w]:
                        alive[find(parent, n + w)] = True
                var dead = List[Bool](length=2 * n, fill=False)
                var newly = 0
                for v in range(n):
                    if used[v]:
                        var root = find(parent, v)
                        if not alive[root] and not dead[root]:
                            dead[root] = True
                            newly += 1
                if newly > 0:
                    var any_alive = False
                    for w in range(n):
                        if used[n + w]:
                            any_alive = True
                    if newly > 1 or shut or any_alive:
                        continue
                    shut = True
                if shut:
                    var any_alive = False
                    for w in range(n):
                        if used[n + w]:
                            any_alive = True
                    if any_alive:
                        continue
                var names = List[Int](length=n, fill=0)
                var seen = List[Int]()
                var bits = List[Int](length=n, fill=0)
                var key = String(Int(shut))
                for w in range(n):
                    if used[n + w]:
                        var root = find(parent, n + w)
                        var at = -1
                        for i in range(len(seen)):
                            if seen[i] == root:
                                at = i
                        if at < 0:
                            at = len(seen)
                            seen.append(root)
                        names[w] = at + 1
                    bits[w] = degree[n + w] % 2
                    key += String(":", names[w], ".", bits[w])
                var total = score[s] + count + visited
                var old = states.get(key)
                if old:
                    var i = old.value()
                    new_score[i] = max(new_score[i], total)
                else:
                    states[key] = len(new_score)
                    new_labels.append(names.copy())
                    new_parity.append(bits.copy())
                    new_closed.append(shut)
                    new_score.append(total)
        labels = new_labels^
        parity = new_parity^
        closed = new_closed^
        score = new_score^
    # the last step left an empty level, so every good state has closed
    var best = -1
    for s in range(len(score)):
        if closed[s]:
            best = max(best, score[s])
    return best


def exact_check(g: Adj, height: Int, ragged: Int, mut tested: Int, mut constant: Int) raises:
    """Columns run from a random floor to a random ceiling. Report whether
    L(x) + level or L(x) - level is constant on the theorem's range."""
    var n = len(g)
    var low = List[Int]()
    var high = List[Int]()
    for v in range(n):
        low.append(0 if v == 0 else Int(random_ui64(0, UInt64(ragged))))
        high.append(height - Int(random_ui64(0, UInt64(ragged))))
    var h0 = 0
    var h1 = height
    var all = 0
    for v in range(n):
        h0 = max(h0, low[v])
        h1 = min(h1, high[v])
        all += high[v] - low[v] + 1
    var p = Prism(g, low^, high^)
    var ends = 0
    for v in range(n):
        ends += p.near[v].__len__()
    var total = all
    for v in range(n):
        for h in range(height):
            for w in p.near[v]:
                if p.has(v, h) and p.has(w, h + 1):
                    total += 1
    # |V_G| even: L(x) + level is constant. Odd: L(x) - level.
    var sign = 1 if n % 2 == 0 else -1
    var diameter = n - 1
    # M from one end in the middle: kappa minus the distance to the odd side
    var middle = (h0 + h1) // 2
    var value = longest(p, height, 0, middle)
    var away = middle - h0 if sign == 1 else h1 - middle
    var m = total - value - away
    var first = h0 + m + diameter + 1 if sign == 1 else h0 + m // 2 + 1
    var last = h1 - m // 2 - 1 if sign == 1 else h1 - m - diameter - 1
    if first > middle or middle > last:
        return
    var want = value + sign * middle
    for h in range(first, last + 1):
        for v in range(n):
            tested += 1
            if longest(p, height, v, h) + sign * h == want:
                constant += 1


def small_prisms() raises:
    seed(7)
    var graphs: List[Adj] = [[[1], [0]], [[1], [0, 2], [1]], [[1, 2], [0, 2], [0, 1]]]
    var names: List[String] = ["edge", "path of 3", "triangle"]
    for i in range(len(graphs)):
        var tested = 0
        var constant = 0
        for _trial in range(6):
            exact_check(graphs[i], 14, 2, tested, constant)
        print(
            "prism over the ", names[i], ": ", constant, " of ", tested,
            " ends in range agree with the theorem", sep="",
        )
        if tested == 0 or constant != tested:
            raise Error("the band theorem fails, or nothing was tested")


# --------------------------------------------- 2. G4 and G5: T-joins and walks


struct Join(Movable):
    """A set of removed edges J. The walk uses all the others."""

    var n: Int
    var adj: List[List[Int]]
    var a: List[Int]
    var b: List[Int]
    var inj: List[Bool]

    def __init__(out self, g: Adj):
        self.n = len(g)
        self.adj = List[List[Int]]()
        for _ in range(self.n):
            self.adj.append(List[Int]())
        self.a = List[Int]()
        self.b = List[Int]()
        self.inj = List[Bool]()
        for u in range(self.n):
            for w in g[u]:
                if u < w:
                    self.adj[u].append(len(self.a))
                    self.adj[w].append(len(self.a))
                    self.a.append(u)
                    self.b.append(w)
                    self.inj.append(False)

    def other(self, e: Int, u: Int) -> Int:
        return self.a[e] + self.b[e] - u

    def shuffle(mut self):
        for u in range(self.n):
            for i in range(len(self.adj[u]) - 1, 0, -1):
                var j = Int(random_ui64(0, UInt64(i)))
                self.adj[u].swap_elements(i, j)

    def augment(mut self, u: Int, want: List[Bool], mut mate: List[Int], mut seen: List[Int], stamp: Int) -> Bool:
        var row = self.adj[u].copy()
        for e in row:
            var w = self.other(e, u)
            if not want[w] or seen[w] == stamp:
                continue
            seen[w] = stamp
            var free = mate[w] < 0
            if not free:
                var back = self.other(mate[w], w)
                free = self.augment(back, want, mate, seen, stamp)
            if free:
                mate[w] = e
                mate[u] = e
                return True
        return False

    def solve(mut self, want: List[Bool], side: List[Int]) -> Bool:
        """A T-join for T = want: a maximum matching of G[T], then shortest
        paths between what is left. G without loops is bipartite (side)."""
        for e in range(len(self.inj)):
            self.inj[e] = False
        var mate = List[Int](length=self.n, fill=-1)
        var seen = List[Int](length=self.n, fill=-1)
        for u in range(self.n):
            if want[u] and side[u] == 0 and mate[u] < 0:
                _ = self.augment(u, want, mate, seen, u)
        var left = List[Bool](length=self.n, fill=False)
        for u in range(self.n):
            if want[u]:
                if mate[u] < 0:
                    left[u] = True
                elif side[u] == 0:
                    self.inj[mate[u]] = True
        for u in range(self.n):
            if not left[u]:
                continue
            left[u] = False
            var via = List[Int](length=self.n, fill=-1)
            var queue: List[Int] = [u]
            var head = 0
            var found = -1
            while head < len(queue) and found < 0:
                var v = queue[head]
                head += 1
                for e in self.adj[v]:
                    var w = self.other(e, v)
                    if w == u or via[w] >= 0 or self.inj[e]:
                        continue
                    via[w] = e
                    queue.append(w)
                    if left[w]:
                        found = w
                        break
            if found < 0:
                return False
            left[found] = False
            var x = found
            while x != u:
                var e = via[x]
                self.inj[e] = not self.inj[e]
                x = self.other(e, x)
        return True

    def cost(self) -> Int:
        """|J| + isolated vertices, or -1 if the rest is not connected."""
        var removed = 0
        for e in range(len(self.inj)):
            if self.inj[e]:
                removed += 1
        var seen = List[Bool](length=self.n, fill=False)
        var isolated = 0
        var parts = 0
        for s in range(self.n):
            if seen[s]:
                continue
            seen[s] = True
            var queue: List[Int] = [s]
            var head = 0
            while head < len(queue):
                var v = queue[head]
                head += 1
                for e in self.adj[v]:
                    var w = self.other(e, v)
                    if not self.inj[e] and not seen[w]:
                        seen[w] = True
                        queue.append(w)
            if len(queue) == 1:
                isolated += 1
            else:
                parts += 1
        return removed + isolated if parts == 1 else -1

    def best(mut self, want: List[Bool], side: List[Int], tries: Int) -> Int:
        """The least cost found: an upper bound on kappa."""
        var least = Int.max
        for _ in range(tries):
            if self.solve(want, side):
                var found = self.cost()
                if found >= 0:
                    least = min(least, found)
            self.shuffle()
        return least


def odd_vertices(g: Adj, root: Int) -> List[Bool]:
    var want = List[Bool]()
    for v in range(len(g)):
        want.append(len(g[v]) % 2 == 1)
    want[root] = not want[root]
    return want^


def lengths_reach_down(mut j: Join, end: Int, dist: List[Int]) raises -> Int:
    """Shrink the walk that j holds to `end`, one cycle at a time, and return the
    least length from which every length up to the longest has a walk.

    A connected edge set H with the right parities gives every length in
    [|H|, |H| + |V(H)|], by leaving out loops."""
    var live = List[Bool]()
    var size = 0
    var degree = List[Int](length=j.n, fill=0)
    for e in range(len(j.inj)):
        live.append(not j.inj[e])
        if live[e]:
            size += 1
            degree[j.a[e]] += 1
            degree[j.b[e]] += 1
    var bottom = size
    while True:
        # a BFS tree of H; any edge of H outside it closes a cycle
        var via = List[Int](length=j.n, fill=-1)
        var depth = List[Int](length=j.n, fill=-1)
        depth[0] = 0
        var queue: List[Int] = [0]
        var head = 0
        while head < len(queue):
            var v = queue[head]
            head += 1
            for e in j.adj[v]:
                var w = j.other(e, v)
                if live[e] and depth[w] < 0:
                    depth[w] = depth[v] + 1
                    via[w] = e
                    queue.append(w)
        var shrunk = False
        for e in range(len(live)):
            var x = j.a[e]
            var y = j.b[e]
            if not live[e] or via[x] == e or via[y] == e or depth[x] < 0:
                continue
            var cycle: List[Int] = [e]
            while x != y:
                if depth[x] >= depth[y]:
                    cycle.append(via[x])
                    x = j.other(via[x], x)
                else:
                    cycle.append(via[y])
                    y = j.other(via[y], y)
            # remove it if what is left is connected and overlaps in length
            for f in cycle:
                live[f] = False
                degree[j.a[f]] -= 1
                degree[j.b[f]] -= 1
            var reached = List[Bool](length=j.n, fill=False)
            reached[0] = True
            var walk: List[Int] = [0]
            var at = 0
            var found = 0
            while at < len(walk):
                var v = walk[at]
                at += 1
                for f in j.adj[v]:
                    var w = j.other(f, v)
                    if live[f]:
                        found += 1
                        if not reached[w]:
                            reached[w] = True
                            walk.append(w)
            var fine = found == 2 * (size - len(cycle)) and reached[end]
            fine = fine and size - len(cycle) + len(walk) + 1 >= bottom
            if fine:
                size -= len(cycle)
                bottom = size
                shrunk = True
                break
            for f in cycle:
                live[f] = True
                degree[j.a[f]] += 1
                degree[j.b[f]] += 1
        if not shrunk:
            break
    # paths of length l give [l, 2l + 1]: the shortest one covers up to 2 dist + 1
    if bottom <= 2 * dist[end] + 2:
        bottom = dist[end]
    return bottom


def short_walks(g: Adj, most: Int, tries: Int) -> List[List[Bool]]:
    """By end u and length d <= most, whether a random trail from vertex 0 (or
    one with loops left out) ends at u after d steps."""
    var n = len(g)
    var found = List[List[Bool]]()
    for _ in range(n):
        found.append(List[Bool](length=most + 1, fill=False))
    for _ in range(tries):
        var used = List[Bool](length=n * n, fill=False)
        var seen = List[Bool](length=n, fill=False)
        var vertices = 1
        seen[0] = True
        var v = 0
        var size = 0
        while size <= most:
            for d in range(size, min(size + vertices, most) + 1):
                found[v][d] = True
            var free = List[Int]()
            for w in g[v]:
                if not used[v * n + w]:
                    free.append(w)
            if len(free) == 0:
                break
            var w = free[Int(random_ui64(0, UInt64(len(free) - 1)))]
            used[v * n + w] = True
            used[w * n + v] = True
            if not seen[w]:
                seen[w] = True
                vertices += 1
            v = w
            size += 1
    return found^


def big_history() raises:
    seed(1)
    var g: Adj = [List[Int]()]
    for _ in range(3):
        g = unfold(g, 0, TRAIL).graph.copy()
    var n = len(g)
    var dist = distances(g, 0)
    var side = List[Int]()
    for u in range(n):
        side.append(dist[u] % 2)
    var j = Join(g)
    var total = edges(g) + n
    var long = List[Int]()
    var floor = 0
    for u in range(n):
        var want = odd_vertices(g, 0)
        want[u] = not want[u]
        var least = Int.max
        var kept = List[Bool]()
        for _ in range(60):
            if j.solve(want, side):
                var found = j.cost()
                if found >= 0 and found < least:
                    least = found
                    kept = j.inj.copy()
            j.shuffle()
        long.append(total - least)
        # the shuffles keep edge numbers, so the best J can be put back
        j.inj = kept^
        floor = max(floor, lengths_reach_down(j, u, dist))
    var top = 0
    var low = Int.max
    for u in range(n):
        top = max(top, long[u])
        low = min(low, long[u])
    print("G4: ", n, " nodes, ", edges(g), " edges, longest walks ", low, " to ", top, sep="")
    print("every end has all lengths from", floor, "or less up to its longest")

    # G5: ud - w(d+1) for every certified length d of u and w in N[u]
    var short = short_walks(g, floor, 40000)
    var index = List[Int](length=(top + 2) * n, fill=-1)
    index[0] = 0

    def certified(u: Int, d: Int) {imm long, imm dist, imm floor, imm short} -> Bool:
        if d >= floor:
            return d <= long[u]
        return short[u][d] or (dist[u] <= d and d <= 2 * dist[u] + 1)

    # from this level on, every end has every length up to its longest
    var from_level = 0
    for u in range(n):
        for d in range(floor):
            if d >= dist[u] and not certified(u, d):
                from_level = max(from_level, d + 1)
    print("certified: every length from", from_level, "for every end of G4")

    for u in range(n):
        for d in range(long[u] + 1):
            if certified(u, d):
                index[d * n + u] = 0
                index[(d + 1) * n + u] = 0
                for w in g[u]:
                    index[(d + 1) * n + w] = 0
    var level = List[Int]()
    for d in range(top + 2):
        for v in range(n):
            if index[d * n + v] == 0:
                index[d * n + v] = len(level)
                level.append(d)
    var h = Adj()
    for _ in range(len(level)):
        h.append(List[Int]())
    for u in range(n):
        for d in range(long[u] + 1):
            if certified(u, d):
                var x = index[d * n + u]
                var near = g[u].copy()
                near.append(u)
                for w in near:
                    var y = index[(d + 1) * n + w]
                    h[x].append(y)
                    h[y].append(x)
    var all = edges(h)
    print("G5: at least", len(h), "nodes and", all, "edges")

    var h0 = max(from_level, dist[n - 1])
    var h1 = low
    var parity = List[Int]()
    for i in range(len(h)):
        parity.append(level[i] % 2)
    var big = Join(h)
    var diameter = 0
    for d in dist:
        diameter = max(diameter, 2 * d)
    print("band: levels", h0, "to", h1, "and |G4| =", n, "is odd, so L(x) - level should be constant")
    var shares: List[Int] = [25, 40, 55]
    for share in shares:
        var at = h0 + (h1 - h0) * share // 100
        for column in [0, 200]:
            var x = index[at * n + column]
            var want = odd_vertices(h, 0)
            want[x] = not want[x]
            var kappa = big.best(want, parity, 40)
            var m = kappa - (h1 - at)
            var first = h0 + m // 2 + 1
            var last = h1 - m - diameter - 1
            print(
                "  level ", at, " vertex ", column, ": L = ", all + len(h) - kappa, ", kappa + level = ", kappa + at,
                ", M = ", m, ", theorem applies on levels ", first, " to ", last, sep="", flush=True,
            )


def main() raises:
    small_prisms()
    big_history()
