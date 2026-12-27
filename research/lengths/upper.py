"""Proven upper bounds on the longest path from the root to each node of the main
block of G6 (history 0^w). Needs numpy, networkx and highspy.

    upper.py certify                 global bound; writes upper-global.json
    upper.py targets GOALS I N OUT   per-node bounds, slice I of N
    upper.py branch GOALS OUT        the same with case splits, for stubborn nodes

Linear program: x[e] = 1 if the path uses edge e, y[w] = 1 if it visits w; an
extra vertex T is joined to every possible end.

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
proposes pi and lam, and check_upper.py re-derives every bound from them.
"""
import json
import sys
import time

import highspy
import networkx as nx
import numpy as np

from check_upper import check, check_tree

sys.path.insert(0, __file__.rsplit("/", 2)[0] + "/src")
from unfolding import history, word  # noqa: E402

K = 1 << 24
T = "T"


def main_block():
    """(block, root): the largest 2-connected block of G6, vertices named by word."""
    *_, (g, r) = history("000000")
    name = {x: ".".join(map(str, word(x))) for x in g}
    G = nx.Graph([(name[u], name[v]) for u in g for v in g[u]])
    B = max(nx.biconnected_components(G), key=len)
    assert name[r] in B
    return G.subgraph(B).copy(), name[r]


class Model:
    def __init__(self, H, r):
        self.r = r
        self.V = [v for v in H if v != r]
        self.E = list(H.edges) + [(v, T) for v in self.V]
        self.m = len(self.E)
        self.y = {v: self.m + i for i, v in enumerate(self.V)}
        self.n = self.m + len(self.V)
        self.c = [1] * H.number_of_edges() + [0] * (self.n - H.number_of_edges())
        self.end_edge = {v: H.number_of_edges() + i for i, v in enumerate(self.V)}
        self.inc = {v: [] for v in [r, T, *self.V]}
        for i, (a, b) in enumerate(self.E):
            self.inc[a].append(i)
            self.inc[b].append(i)
        self.rows = []  # (columns, coefficients, rhs, is_cut, description)
        for v in self.V:
            self.rows.append((self.inc[v] + [self.y[v]], [1] * len(self.inc[v]) + [-2], 0, False, ["node", v]))
        for t in (r, T):
            self.rows.append((self.inc[t], [1] * len(self.inc[t]), 1, False, ["end", t]))
        self.seen_cuts = set()
        self.upper = [1] * self.n
        self.lower = [0] * self.n
        h = self.h = highspy.Highs()
        h.setOptionValue("output_flag", False)
        for j in range(self.n):
            h.addCol(float(self.c[j]), 0.0, 1.0, 0, [], [])
        h.changeObjectiveSense(highspy.ObjSense.kMaximize)
        for row in self.rows:
            self._add(row)

    def _add(self, row):
        cols, vals, rhs, cut = row[:4]
        self.h.addRow(rhs, highspy.kHighsInf if cut else rhs, len(cols),
                      np.array(cols, dtype=np.int32), np.array(vals, dtype=float))
        # Costly slack, so a case with no path at all still has a solution, whose
        # duals certify a very low bound. The certificate never sees the slack.
        i = self.h.getNumRow() - 1
        for sign in (1.0,) if cut else (1.0, -1.0):
            self.h.addCol(-1000.0, 0.0, highspy.kHighsInf, 1,
                          np.array([i], dtype=np.int32), np.array([sign]))

    def break_twins(self, t):
        """Twins (same neighbours, neither r nor t) may be swapped in any path,
        so we may ask y[a] >= y[b] for them."""
        near = {}
        for v in self.V:
            if v != t:
                key = frozenset(a if b == v else b for a, b in (self.E[i] for i in self.inc[v]) if T not in (a, b))
                near.setdefault(key, []).append(v)
        for group in near.values():
            for a, b in zip(group, group[1:]):
                row = ([self.y[a], self.y[b]], [1, -1], 0, True, ["twin", a, b])
                self.rows.append(row)
                self._add(row)

    def set_target(self, t):
        """Paths must end at t (None: anywhere)."""
        self.target = t
        for v, j in self.end_edge.items():
            self.upper[j] = 1 if t is None or v == t else 0
            self.h.changeColBounds(j, 0.0, float(self.upper[j]))

    def fix(self, j, low, high):
        self.lower[j], self.upper[j] = low, high
        self.h.changeColBounds(j, float(low), float(high))

    def variable(self, j):
        return ["x", *self.E[j]] if j < self.m else ["y", self.V[j - self.m]]

    def split(self, goal, seconds, depth=0, count=None):
        """Branch and bound until every case is certified to be <= goal."""
        u, rows = self.bound(20, goal=goal, stall=12)
        if count is not None:
            count[0] += 1
            if count[0] % 25 == 0:
                print("cases", count[0], "depth", depth, "bound", u, "goal", goal, flush=True)
        if u <= goal:
            return u, ["leaf", rows]
        if time.time() > seconds or depth > 40:
            return u, ["leaf", rows]
        solution = self.h.getSolution().col_value
        if not solution:
            return u, ["leaf", rows]
        x = np.array(solution)[: self.n]
        # Split at the two ends of the path first, then on the least integral.
        score = np.abs(x - 0.5)
        # A decision about a node is worth more than one about an edge.
        y = score[self.m:]
        y[y < 0.49] -= 0.5
        for end in (self.r, self.target):
            for i in self.inc.get(end, []):
                if score[i] < 0.49 and self.E[i][1] != T:
                    score[i] -= 1
        j = int(np.argmin(score))
        if abs(x[j] - 0.5) > 0.499:
            return u, ["leaf", rows]
        keep = self.lower[j], self.upper[j]
        cases = []
        for value in (int(x[j] < 0.5), int(x[j] >= 0.5)):
            self.fix(j, value, value)
            cases.append((value, *self.split(goal, seconds, depth + 1, count)))
            self.fix(j, *keep)
        cases.sort()
        return (max(c[1] for c in cases),
                ["split", self.variable(j), cases[0][2], cases[1][2]])

    def add_cut(self, S, w):
        cols = [i for i, (a, b) in enumerate(self.E) if (a in S) != (b in S)]
        key = (tuple(cols), w)
        if key in self.seen_cuts:
            return False
        self.seen_cuts.add(key)
        row = (cols + [self.y[w]], [1] * len(cols) + [-2], 0, True, ["connect", sorted(S), w])
        self.rows.append(row)
        self._add(row)
        return True

    def add_parity_cut(self, S, F):
        """S is a set of vertices, F an odd set of edge numbers in its cut, where
        -1 stands for the extra edge T - r."""
        cols = [i for i, (a, b) in enumerate(self.E) if (a in S) != (b in S)]
        vals = [-1 if i in F else 1 for i in cols]
        # The extra edge has x = 1, so it adds 1 if it crosses the cut outside F.
        crosses = (self.r in S) != (T in S)
        rhs = 1 - len(F - {-1}) - int(crosses and -1 not in F)
        key = (tuple(cols), tuple(vals), rhs)
        if key in self.seen_cuts:
            return False
        self.seen_cuts.add(key)
        names = [["closing"] if i == -1 else list(self.E[i]) for i in F]
        row = (cols, vals, rhs, True, ["parity", sorted(S), names])
        self.rows.append(row)
        self._add(row)
        return True

    def separate_parity(self, x):
        """Heuristic: try the components of the fractional edges."""
        added = 0
        for eps in (1e-6, 0.15, 0.3, 0.45):
            S = nx.Graph()
            S.add_nodes_from([self.r, T, *self.V])
            S.add_edges_from(e for i, e in enumerate(self.E) if eps < x[i] < 1 - eps)
            for C in list(nx.connected_components(S)):
                if len(C) == len(S):
                    continue
                cut = [(x[i], i) for i, (a, b) in enumerate(self.E) if (a in C) != (b in C)]
                if (self.r in C) != (T in C):
                    cut.append((1.0, -1))
                if not cut:
                    continue
                F = {i for v, i in cut if v > 0.5}
                if len(F) % 2 == 0:
                    F ^= {min(cut, key=lambda p: abs(p[0] - 0.5))[1]}
                slack = sum(1 - v if i in F else v for v, i in cut)
                if slack < 1 - 1e-4:
                    added += self.add_parity_cut(C, F)
        return added

    def separate_parity_exact(self, x, limit=80):
        """Padberg and Rao: a violated parity inequality exists iff some cut of
        the Gomory-Hu tree of capacities min(x, 1 - x) is violated and odd."""
        W = nx.Graph()
        W.add_nodes_from([self.r, T, *self.V])
        odd = {v: 0 for v in W}
        odd[self.r] ^= 1  # the closing edge, x = 1
        odd[T] ^= 1
        for i, (a, b) in enumerate(self.E):
            if x[i] > 1e-6:
                W.add_edge(a, b, capacity=max(min(x[i], 1 - x[i]), 1e-9))
            if x[i] > 0.5:
                odd[a] ^= 1
                odd[b] ^= 1
        added = 0
        for part in nx.connected_components(W):
            if len(part) < 2:
                continue
            tree = nx.gomory_hu_tree(W.subgraph(part))
            for a, b, w in sorted(tree.edges(data="weight"), key=lambda e: e[2]):
                if w >= 1 - 1e-4 or added >= limit:
                    break
                tree.remove_edge(a, b)
                S = nx.node_connected_component(tree, a)
                tree.add_edge(a, b, weight=w)
                cut = [(x[i], i) for i, (p, q) in enumerate(self.E) if (p in S) != (q in S)]
                if (self.r in S) != (T in S):
                    cut.append((1.0, -1))
                F = {i for v, i in cut if v > 0.5}
                if len(F) % 2 == 0:
                    F ^= {min(cut, key=lambda p: abs(p[0] - 0.5))[1]}
                if sum(1 - v if i in F else v for v, i in cut) < 1 - 1e-4:
                    added += self.add_parity_cut(S, F)
        return added

    def separate(self, x, limit=60):
        S = nx.Graph()
        S.add_nodes_from([self.r, T, *self.V])
        for i, (a, b) in enumerate(self.E):
            if x[i] > 1e-6:
                S.add_edge(a, b, capacity=x[i])
        added = 0
        for C in nx.connected_components(S):
            if self.r not in C and T not in C and len(C) > 1:
                w = max(C, key=lambda v: x[self.y[v]])
                if x[self.y[w]] > 1e-6:
                    added += self.add_cut(C, w)
        if added:
            return added
        S.add_edge(self.r, T, capacity=10.0)
        done = set()
        for w in sorted(self.V, key=lambda v: -x[self.y[v]]):
            if x[self.y[w]] < 0.05 or added >= limit:
                break
            if w in done:
                continue
            value, (_, far) = nx.minimum_cut(S, self.r, w)
            if value < 2 * x[self.y[w]] - 1e-4:
                added += self.add_cut(far - {T}, w)
                done |= far
        return added

    def certified(self, duals):
        """Exact integer bound from the solver's dual values."""
        reduced = [K * c for c in self.c]
        total = 0
        used = []
        for i, ((cols, vals, rhs, cut, _), d) in enumerate(zip(self.rows, duals)):
            p = round(float(d) * K)
            if cut:  # as  lam * (C x) >= 0  with lam >= 0
                lam = abs(p)
                if not lam:
                    continue
                total -= lam * rhs
                for j, a in zip(cols, vals):
                    reduced[j] += lam * a
                used.append((i, lam))
            else:
                if not p:
                    continue
                total += p * rhs
                for j, a in zip(cols, vals):
                    reduced[j] -= p * a
                used.append((i, p))
        total += sum(q * (hi if q > 0 else lo)
                     for q, lo, hi in zip(reduced, self.lower, self.upper))
        return total // K, used

    def bound(self, seconds, goal=-1, stall=40):
        """Add cuts until the certified bound reaches `goal`, none is violated,
        the time is up, or progress stops. Returns (bound, certificate)."""
        t0, best, values = time.time(), None, []
        while True:
            self.h.run()
            sol = self.h.getSolution()
            if self.h.getModelStatus() != highspy.HighsModelStatus.kOptimal:
                # An infeasible case still has a certificate: push the cuts'
                # multipliers until the bound drops, or give up.
                return best or (len(self.V) + 1, [])
            u, used = self.certified(sol.row_dual)
            if best is None or u < best[0]:
                best = (u, [self.rows[i][4] + [p] for i, p in used])
            values.append(self.h.getInfo().objective_function_value)
            if u <= goal or (len(values) > stall and values[-stall] - values[-1] < 0.05):
                return best
            x = sol.col_value
            added = self.separate_parity(x) + self.separate(x)
            added = added or self.separate_parity_exact(x)
            if time.time() - t0 > seconds or not added:
                return best


def checked(M, target, bound):
    """Verify a certificate with the independent checker."""
    u, rows = bound
    edges = M.E[: M.m - len(M.V)]
    assert check(edges, M.r, target, (K, rows)) == u
    return u


def branch(goals, out, seconds=300):
    """For nodes the plain linear program leaves open. Writes each certificate."""
    H, r = main_block()
    with open(goals) as f:
        want = [(t, int(w)) for t, w in (line.split() for line in f)]
    edges = None
    for t, w in want:
        M = Model(H, r)
        M.bound(120)
        M.set_target(t)
        M.break_twins(t)
        count = [0]
        u, tree = M.split(w + 1, time.time() + seconds, count=count)
        edges = M.E[: M.m - len(M.V)]
        assert check_tree(edges, r, t, K, tree) == u
        with open(out, "a") as f:
            print(t, u, w, count[0], file=f, flush=True)


def certify():
    H, r = main_block()
    M = Model(H, r)
    best = M.bound(1500)
    u = checked(M, None, best)
    with open("upper-global.json", "w") as f:
        json.dump({"K": K, "root": r, "bound": u, "edges": M.E[: M.m - len(M.V)],
                   "rows": best[1]}, f, separators=(",", ":"))
    print("certified bound", u)


def targets(goals, part, parts, out, seconds=90):
    """`goals` lines: node, longest length witnessed. Bound each node of slice
    `part` until it meets its witness."""
    H, r = main_block()
    with open(goals) as f:
        want = sorted((t, int(w)) for t, w in (line.split() for line in f))
    fresh = None
    with open(out, "w") as f:
        for t, w in want[part::parts]:
            if fresh is None or len(M.rows) > 3000:
                fresh = M = Model(H, r)
                M.bound(120)  # cuts valid for every target
            M.set_target(t)
            u = checked(M, t, M.bound(seconds, goal=w + 1))
            print(t, u, w, len(M.rows), file=f, flush=True)


if __name__ == "__main__":
    if sys.argv[1] == "certify":
        certify()
    elif sys.argv[1] == "branch":
        branch(sys.argv[2], sys.argv[3])
    else:
        targets(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5])
