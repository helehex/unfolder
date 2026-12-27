"""Proven upper bounds on the longest path from the root, by a linear program
with cutting planes.

x[e] = 1 if the path uses edge e, y[w] = 1 if it visits w; an extra node T is
joined to every possible end.

    x(delta(w)) = 2 y[w],   x(delta(r)) = x(delta(T)) = 1,
    x(delta(S)) >= 2 y[w]   for w in S, S avoiding r and T      (no stray cycles)
    x(delta(S) - F) + sum over e in F of (1 - x[e]) >= 1,  |F| odd          (parity)

Parity: join T back to r by one more edge, used by every path (x = 1). Then the
path is a cycle, and a cycle crosses any cut delta(S) an even number of times, so
it cannot use all of an odd set F of the cut and nothing else.

The bound never relies on the solver's arithmetic. For ANY integers pi (free)
and lam >= 0 (one per cut), every path satisfies

    K * length <= pi.b + sum over variables of max(0, K c + lam.C - pi.A),

which `certified` evaluates in exact integer arithmetic. The solver only
proposes pi and lam, and certificate.mojo re-derives every bound from them.
"""

from std.time import perf_counter_ns

from .certificate import CLOSING, CONNECT, END, NODE, PARITY, T, TWIN, Y, Case, Row
from .flow import Network, cut_tree
from .highs import INFINITY, Highs

comptime K = 1 << 24


@fieldwise_init
struct LinearRow(Copyable, Movable):
    var columns: List[Int]
    var values: List[Int]
    var rhs: Int
    var cut: Bool
    """A cut is C x >= rhs, any other row is an equation."""
    var row: Row


struct Bound(Copyable, Movable):
    var value: Int
    var rows: List[Row]

    def __init__(out self, value: Int, var rows: List[Row]):
        self.value = value
        self.rows = rows^


def _set_row(kind: Int, a: Int, b: Int) -> Row:
    return Row(kind, a, b, List[Int](), List[Tuple[Int, Int]](), 0)


struct Model(Movable):
    """The linear program of one block. Nodes are the graph's numbers; inside,
    T is the number `n`, and -1 in F stands for the extra edge T - r."""

    var n: Int
    var r: Int
    var V: List[Int]
    var E: List[Tuple[Int, Int]]
    """The block's edges, then (v, T) for every node v of V."""
    var block: Int
    """How many of E are the block's."""
    var m: Int
    var size: Int
    var y: List[Int]
    var end_edge: List[Int]
    var inc: List[List[Int]]
    var rows: List[LinearRow]
    var seen: Dict[String, Bool]
    var lower: List[Int]
    var upper: List[Int]
    var target: Int
    var h: Highs

    def __init__(out self, n: Int, edges: List[Tuple[Int, Int]], r: Int) raises:
        self.n = n
        self.r = r
        self.block = len(edges)
        var nodes = List[Bool](length=n, fill=False)
        for e in edges:
            nodes[e[0]] = True
            nodes[e[1]] = True
        self.V = List[Int]()
        for v in range(n):
            if nodes[v] and v != r:
                self.V.append(v)
        self.E = edges.copy()
        self.end_edge = List[Int](length=n, fill=-1)
        for v in self.V:
            self.end_edge[v] = len(self.E)
            self.E.append((v, n))
        self.m = len(self.E)
        self.y = List[Int](length=n, fill=-1)
        for i in range(len(self.V)):
            self.y[self.V[i]] = self.m + i
        self.size = self.m + len(self.V)
        self.inc = List[List[Int]](length=n + 1, fill=List[Int]())
        for i in range(self.m):
            self.inc[self.E[i][0]].append(i)
            self.inc[self.E[i][1]].append(i)
        self.rows = List[LinearRow]()
        self.seen = Dict[String, Bool]()
        self.lower = List[Int](length=self.size, fill=0)
        self.upper = List[Int](length=self.size, fill=1)
        self.target = T
        self.h = Highs()
        var none = List[Int32]()
        var empty = List[Float64]()
        for j in range(self.size):
            self.h.add_column(1.0 if j < self.block else 0.0, 0.0, 1.0, none, empty)
        self.h.maximize()
        for v in self.V:
            var columns = self.inc[v].copy()
            var values = List[Int](length=len(columns), fill=1)
            columns.append(self.y[v])
            values.append(-2)
            self._add(LinearRow(columns^, values^, 0, False, _set_row(NODE, v, T)))
        for t in [r, n]:
            var values = List[Int](length=len(self.inc[t]), fill=1)
            self._add(LinearRow(self.inc[t].copy(), values^, 1, False, _set_row(END, T if t == n else t, T)))

    def _add(mut self, var row: LinearRow) raises:
        var columns = List[Int32]()
        var values = List[Float64]()
        for c in row.columns:
            columns.append(Int32(c))
        for v in row.values:
            values.append(Float64(v))
        self.h.add_row(Float64(row.rhs), INFINITY if row.cut else Float64(row.rhs), columns, values)
        # Costly slack, so a case with no path at all still has a solution, whose
        # duals certify a very low bound. The certificate never sees the slack.
        var at: List[Int32] = [Int32(self.h.rows() - 1)]
        var signs: List[Float64] = [1.0]
        if not row.cut:
            signs.append(-1.0)
        for sign in signs:
            var value: List[Float64] = [sign]
            self.h.add_column(-1000.0, 0.0, INFINITY, at, value)
        self.rows.append(row^)

    def other(self, i: Int, v: Int) -> Int:
        return self.E[i][1] if self.E[i][0] == v else self.E[i][0]

    def break_twins(mut self, t: Int) raises:
        """Twins (same neighbours, neither r nor t) may be swapped in any path,
        so we may ask y[a] >= y[b] for them."""
        var groups = Dict[String, List[Int]]()
        for v in self.V:
            if v == t:
                continue
            var near = List[Int]()
            for i in self.inc[v]:
                if self.E[i][1] != self.n:
                    near.append(self.other(i, v))
            sort(near)
            var key = String("")
            for w in near:
                key += String(w) + ","
            if key not in groups:
                groups[key] = List[Int]()
            groups[key].append(v)
        for group in groups.values():
            for i in range(1, len(group)):
                var a = group[i - 1]
                var b = group[i]
                var columns: List[Int] = [self.y[a], self.y[b]]
                var values: List[Int] = [1, -1]
                self._add(LinearRow(columns^, values^, 0, True, _set_row(TWIN, a, b)))

    def set_target(mut self, t: Int) raises:
        """Paths must end at t (T: anywhere)."""
        self.target = t
        for v in self.V:
            var j = self.end_edge[v]
            self.upper[j] = 1 if t == T or v == t else 0
            self.h.set_bounds(j, 0.0, Float64(self.upper[j]))

    def fix(mut self, j: Int, low: Int, high: Int) raises:
        self.lower[j] = low
        self.upper[j] = high
        self.h.set_bounds(j, Float64(low), Float64(high))

    def cut_of(self, inside: List[Bool]) -> List[Int]:
        var cut = List[Int]()
        for i in range(self.m):
            if inside[self.E[i][0]] != inside[self.E[i][1]]:
                cut.append(i)
        return cut^

    def names(self, inside: List[Bool]) -> List[Int]:
        var out = List[Int]()
        for v in range(self.n + 1):
            if inside[v]:
                out.append(T if v == self.n else v)
        return out^

    def add_cut(mut self, inside: List[Bool], w: Int) raises -> Int:
        var columns = self.cut_of(inside)
        var key = String("c", w, ":")
        for c in columns:
            key += String(c) + ","
        if key in self.seen:
            return 0
        self.seen[key] = True
        var values = List[Int](length=len(columns), fill=1)
        columns.append(self.y[w])
        values.append(-2)
        var row = _set_row(CONNECT, w, T)
        row.set = self.names(inside)
        self._add(LinearRow(columns^, values^, 0, True, row^))
        return 1

    def add_parity_cut(mut self, inside: List[Bool], chosen: List[Bool], closing: Bool) raises -> Int:
        """`chosen` marks edges of the cut in F, `closing` puts the extra edge in F."""
        var columns = self.cut_of(inside)
        var values = List[Int]()
        var in_cut = 0
        for i in columns:
            values.append(-1 if chosen[i] else 1)
            in_cut += 1 if chosen[i] else 0
        # The extra edge has x = 1, so it adds 1 if it crosses the cut outside F.
        var crosses = inside[self.r] != inside[self.n]
        var rhs = 1 - in_cut - Int(crosses and not closing)
        var key = String("p", rhs, ":")
        for k in range(len(columns)):
            key += String(columns[k] * values[k]) + "," + String(values[k]) + ";"
        if key in self.seen:
            return 0
        self.seen[key] = True
        var row = _set_row(PARITY, T, T)
        row.set = self.names(inside)
        if closing:
            row.chosen.append((CLOSING, CLOSING))
        for i in columns:
            if chosen[i]:
                var e = self.E[i]
                row.chosen.append((e[0], T if e[1] == self.n else e[1]))
        self._add(LinearRow(columns^, values^, rhs, True, row^))
        return 1

    def try_parity(mut self, x: List[Float64], inside: List[Bool]) raises -> Int:
        """Add the most violated parity inequality of the cut of `inside`, if any.
        F is the edges with x > 1/2, its parity corrected where that costs least."""
        var chosen = List[Bool](length=self.m, fill=False)
        var closing = False
        var size = 0
        var best = -2
        var best_gap = 2.0
        var cut = self.cut_of(inside)
        if inside[self.r] != inside[self.n]:
            closing = True
            size += 1
            best = -1
            best_gap = 0.5
        for i in cut:
            if x[i] > 0.5:
                chosen[i] = True
                size += 1
            if abs(x[i] - 0.5) < best_gap:
                best_gap = abs(x[i] - 0.5)
                best = i
        if best == -2:
            return 0
        if size % 2 == 0:
            if best == -1:
                closing = not closing
            else:
                chosen[best] = not chosen[best]
        var slack = 0.0
        for i in cut:
            slack += 1.0 - x[i] if chosen[i] else x[i]
        if inside[self.r] != inside[self.n] and not closing:
            slack += 1.0
        if slack < 1.0 - 1.0e-4:
            return self.add_parity_cut(inside, chosen, closing)
        return 0

    def components(self, x: List[Float64], low: Float64, high: Float64) -> List[List[Int]]:
        """Components of the edges with low < x < high, over all nodes."""
        var seen = List[Bool](length=self.n + 1, fill=False)
        var out = List[List[Int]]()
        var starts: List[Int] = [self.r, self.n]
        for v in self.V:
            starts.append(v)
        for s in starts:
            if seen[s]:
                continue
            seen[s] = True
            var part: List[Int] = [s]
            var at = 0
            while at < len(part):
                var u = part[at]
                at += 1
                for i in self.inc[u]:
                    var w = self.other(i, u)
                    if not seen[w] and low < x[i] and x[i] < high:
                        seen[w] = True
                        part.append(w)
            out.append(part^)
        return out^

    def mask(self, part: List[Int]) -> List[Bool]:
        var inside = List[Bool](length=self.n + 1, fill=False)
        for v in part:
            inside[v] = True
        return inside^

    def separate_parity(mut self, x: List[Float64]) raises -> Int:
        """Heuristic: try the components of the fractional edges."""
        var added = 0
        for eps in [1.0e-6, 0.15, 0.3, 0.45]:
            for part in self.components(x, eps, 1.0 - eps):
                if len(part) != len(self.V) + 2:
                    added += self.try_parity(x, self.mask(part))
        return added

    def separate_parity_exact(mut self, x: List[Float64], limit: Int = 80) raises -> Int:
        """Padberg and Rao: a violated parity inequality exists iff some cut of
        the Gomory-Hu tree of capacities min(x, 1 - x) is violated and odd."""
        var net = Network(self.n + 1)
        var near = List[List[Int]](length=self.n + 1, fill=List[Int]())
        for i in range(self.m):
            if x[i] > 1.0e-6:
                var a = self.E[i][0]
                var b = self.E[i][1]
                net.add_edge(a, b, max(min(x[i], 1.0 - x[i]), 1.0e-9))
                near[a].append(b)
                near[b].append(a)
        var parent = List[Int](length=self.n + 1, fill=-1)
        var weight = List[Float64](length=self.n + 1, fill=0.0)
        var added = 0
        var seen = List[Bool](length=self.n + 1, fill=False)
        for s in range(self.n + 1):
            if seen[s] or not near[s]:
                continue
            seen[s] = True
            var part: List[Int] = [s]
            var at = 0
            while at < len(part):
                for w in near[part[at]]:
                    if not seen[w]:
                        seen[w] = True
                        part.append(w)
                at += 1
            cut_tree(net, part, parent, weight)
            var children = List[List[Int]](length=self.n + 1, fill=List[Int]())
            for k in range(1, len(part)):
                children[parent[part[k]]].append(part[k])
            # Tree edges, lightest first.
            var done = List[Bool](length=len(part), fill=False)
            while added < limit:
                var low = -1
                for k in range(1, len(part)):
                    if not done[k] and (low < 0 or weight[part[k]] < weight[part[low]]):
                        low = k
                if low < 0 or weight[part[low]] >= 1.0 - 1.0e-4:
                    break
                done[low] = True
                var side: List[Int] = [part[low]]
                var next = 0
                while next < len(side):
                    for c in children[side[next]]:
                        side.append(c)
                    next += 1
                added += self.try_parity(x, self.mask(side))
        return added

    def separate(mut self, x: List[Float64], limit: Int = 60) raises -> Int:
        var added = 0
        # Parts of the support that neither the root nor T reaches.
        for part in self.components(x, 1.0e-6, 2.0):
            var inside = self.mask(part)
            if not inside[self.r] and not inside[self.n] and len(part) > 1:
                var w = part[0]
                for v in part:
                    if x[self.y[v]] > x[self.y[w]]:
                        w = v
                if x[self.y[w]] > 1.0e-6:
                    added += self.add_cut(inside, w)
        if added:
            return added
        var net = Network(self.n + 1)
        for i in range(self.m):
            if x[i] > 1.0e-6:
                net.add_edge(self.E[i][0], self.E[i][1], x[i])
        net.add_edge(self.r, self.n, 10.0)
        var done = List[Bool](length=self.n + 1, fill=False)
        # Nodes by y, largest first.
        var order = self.V.copy()
        var taken = List[Bool](length=self.n, fill=False)
        for _ in range(len(order)):
            if added >= limit:
                break
            var w = -1
            for v in order:
                if not taken[v] and (w < 0 or x[self.y[v]] > x[self.y[w]]):
                    w = v
            if x[self.y[w]] < 0.05:
                break
            taken[w] = True
            if done[w]:
                continue
            var value = net.max_flow(self.r, w)
            if value < 2.0 * x[self.y[w]] - 1.0e-4:
                var far = net.sink_side(w)
                far[self.n] = False
                added += self.add_cut(far, w)
                for v in range(self.n):
                    done[v] = done[v] or far[v]
        return added

    def certified(self, duals: List[Float64]) -> Bound:
        """Exact integer bound from the solver's dual values."""
        var reduced = List[Int](length=self.size, fill=0)
        for j in range(self.block):
            reduced[j] = K
        var total = 0
        var used = List[Row]()
        for i in range(len(self.rows)):
            ref row = self.rows[i]
            var p = Int(round(duals[i] * Float64(K)))
            if row.cut:  # as  lam * (C x) >= 0  with lam >= 0
                p = abs(p)
            if not p:
                continue
            total += -p * row.rhs if row.cut else p * row.rhs
            for k in range(len(row.columns)):
                reduced[row.columns[k]] += p * row.values[k] if row.cut else -p * row.values[k]
            var kept = row.row.copy()
            kept.mult = p
            used.append(kept^)
        for j in range(self.size):
            total += reduced[j] * (self.upper[j] if reduced[j] > 0 else self.lower[j])
        return Bound(total // K, used^)

    def bound(mut self, seconds: Int, goal: Int = -1, stall: Int = 40) raises -> Bound:
        """Add cuts until the certified bound reaches `goal`, none is violated,
        the time is up, or progress stops."""
        var t0 = perf_counter_ns()
        var best = Bound(len(self.V) + 1, List[Row]())
        var have = False
        var values = List[Float64]()
        var x = List[Float64]()
        var duals = List[Float64]()
        while True:
            if not self.h.solve():
                # An infeasible case still has a certificate: push the cuts'
                # multipliers until the bound drops, or give up.
                return best^
            self.h.solution(x, duals)
            var u = self.certified(duals)
            if not have or u.value < best.value:
                best = u^
                have = True
            values.append(self.h.objective())
            if best.value <= goal or (
                len(values) > stall and values[len(values) - stall] - values[len(values) - 1] < 0.05
            ):
                return best^
            var added = self.separate_parity(x) + self.separate(x)
            if not added:
                added = self.separate_parity_exact(x)
            if perf_counter_ns() - t0 > seconds * 1_000_000_000 or not added:
                return best^

    def split(
        mut self, goal: Int, deadline: Int, mut cases: List[Case], depth: Int, mut count: Int
    ) raises -> Tuple[Int, Int]:
        """Branch and bound until every case is certified to be <= goal. Returns
        the bound and the index of this case in `cases`."""
        var found = self.bound(20, goal=goal, stall=12)
        count += 1
        if count % 25 == 0:
            print("cases", count, "depth", depth, "bound", found.value, "goal", goal, flush=True)
        var u = found.value
        var leaf = Case(T, T, -1, -1, found.rows.copy())
        var j = -1
        var x = List[Float64]()
        var duals = List[Float64]()
        if u > goal and perf_counter_ns() <= deadline and depth <= 40:
            self.h.solution(x, duals)
            # Split at the two ends of the path first, then on the least integral.
            var score = List[Float64]()
            for k in range(self.size):
                score.append(abs(x[k] - 0.5))
            # A decision about a node is worth more than one about an edge.
            for k in range(self.m, self.size):
                if score[k] < 0.49:
                    score[k] -= 0.5
            for end in [self.r, self.target]:
                if end >= 0:
                    for i in self.inc[end]:
                        if score[i] < 0.49 and self.E[i][1] != self.n:
                            score[i] -= 1.0
            j = 0
            for k in range(self.size):
                if score[k] < score[j]:
                    j = k
            if abs(x[j] - 0.5) > 0.499:
                j = -1
        if j < 0:
            cases.append(leaf^)
            return (u, len(cases) - 1)
        var low = self.lower[j]
        var high = self.upper[j]
        var bounds: List[Int] = [0, 0]
        var at: List[Int] = [0, 0]
        var first = Int(x[j] < 0.5)
        for turn in range(2):
            var value = first if turn == 0 else 1 - first
            self.fix(j, value, value)
            var got = self.split(goal, deadline, cases, depth + 1, count)
            bounds[value] = got[0]
            at[value] = got[1]
            self.fix(j, low, high)
        var u_end = self.E[j][0] if j < self.m else self.V[j - self.m]
        var v_end = Y
        if j < self.m:
            v_end = T if self.E[j][1] == self.n else self.E[j][1]
        cases.append(Case(u_end, v_end, at[0], at[1], List[Row]()))
        return (max(bounds[0], bounds[1]), len(cases) - 1)
