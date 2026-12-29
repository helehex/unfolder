"""Uniform random choices on G_k, for docs/walks/walks.md.

Run from research/: mojo run -I mojo mojo/walks.mojo

A choice function f gives each vertex a member of its closed neighbourhood N[v].
The orbit of the root under a uniform f, up to its first repeat, is the walk that
steps uniformly in N[v] and stops at its first repeat. Printed here:

1. brute force over every f on the small graphs: the orbits give U(G, r), and
   E prod over cycles (1 - z^length) = det(I - z P);
2. the law of the first repeat time tau, with a rigorous interval;
3. the simple random walk on G_k: degrees, dead nodes, depth;
4. the walk on the merged graph: how often it is no lasso of G (sampled).
"""

from std.math import sqrt
from std.random import seed, random_float64, random_si64

from unfolding.history import history
from unfolding.graph import Graph, unfold


def nbhd(g: Graph, v: Int) -> List[Int]:
    var out = g.adj[v].copy()
    out.append(v)
    return out^


struct Law(Movable):
    """Sums over the self-avoiding paths from the root, weighted by
    prod 1/|N[v]| over all vertices but the last."""

    var n: Int
    var p: List[Float64]
    """At d*n+v, p: the walk is at v at time d (alive or just stopped)."""
    var q: List[Float64]
    """At d*n+v, q: the walk is there and has not repeated."""
    var tau: Float64
    """E[tau] = sum of q."""
    var stay: Float64
    """P(the walk stops by staying)."""
    var same: Float64
    """Expected common steps of two independent walks before they differ."""
    var cut: Float64
    """Total weight of the branches not followed."""
    var tail: List[Float64]
    """Entry d is P(tau > d)."""

    def __init__(out self, n: Int):
        self.n = n
        self.p = List[Float64](length=(n + 1) * n, fill=0.0)
        self.q = List[Float64](length=(n + 1) * n, fill=0.0)
        self.tau = 0
        self.stay = 0
        self.same = 0
        self.cut = 0
        self.tail = List[Float64](length=n + 1, fill=0.0)


def walk(
    g: Graph, v: Int, d: Int, w: Float64, eps: Float64,
    mut used: List[Bool], mut law: Law,
):
    law.q[d * law.n + v] += w
    law.tail[d] += w
    law.tau += w
    var share = w / Float64(len(g.adj[v]) + 1)
    law.p[(d + 1) * law.n + v] += share
    law.stay += share
    for u in g.adj[v]:
        law.p[(d + 1) * law.n + u] += share
        if not used[u]:
            if share < eps:
                law.cut += share
                continue
            law.same += share * share
            used[u] = True
            walk(g, u, d + 1, share, eps, used, law)
            used[u] = False


def law_of(g: Graph, r: Int, eps: Float64) -> Law:
    var law = Law(g.size())
    law.p[r] = 1
    var used = List[Bool](length=g.size(), fill=False)
    used[r] = True
    walk(g, r, 0, 1.0, eps, used, law)
    return law^


def det(var m: List[List[Float64]]) -> Float64:
    var n = len(m)
    var out = 1.0
    for c in range(n):
        var best = c
        for i in range(c + 1, n):
            if abs(m[i][c]) > abs(m[best][c]):
                best = i
        if m[best][c] == 0:
            return 0
        if best != c:
            for j in range(n):
                var t = m[c][j]
                m[c][j] = m[best][j]
                m[best][j] = t
            out = -out
        out *= m[c][c]
        for i in range(c + 1, n):
            var k = m[i][c] / m[c][c]
            for j in range(c, n):
                m[i][j] -= k * m[c][j]
    return out


def check_functions(name: String, g: Graph, r: Int) raises:
    """Every f in F(G): orbits against U(G, r), and the determinant identity."""
    var n = g.size()
    var choice = List[List[Int]]()
    var total = 1
    for v in range(n):
        choice.append(nbhd(g, v))
        total *= len(choice[v])
    var seen_edge = List[Bool](length=(n + 1) * n * n, fill=False)
    var visits = List[Int](length=(n + 1) * n, fill=0)
    var zs: List[Float64] = [0.3, 0.7, 0.95]
    var sums = List[Float64](length=len(zs), fill=0.0)
    var f = List[Int](length=n, fill=0)
    var digit = List[Int](length=n, fill=0)
    for code in range(total):
        var k = code
        for v in range(n):
            digit[v] = k % len(choice[v])
            k //= len(choice[v])
            f[v] = choice[v][digit[v]]
        var used = List[Bool](length=n, fill=False)
        var x = r
        var d = 0
        visits[r] += 1
        while not used[x]:
            used[x] = True
            seen_edge[(d * n + x) * n + f[x]] = True
            x = f[x]
            d += 1
            visits[d * n + x] += 1
        # every cycle of f once
        var state = List[Int](length=n, fill=0)
        var prod = List[Float64](length=len(zs), fill=1.0)
        for s in range(n):
            var y = s
            while state[y] == 0:
                state[y] = s + 1
                y = f[y]
            if state[y] == s + 1:
                var length = 1
                var z = f[y]
                while z != y:
                    z = f[z]
                    length += 1
                for i in range(len(zs)):
                    var power = 1.0
                    for _ in range(length):
                        power *= zs[i]
                    prod[i] *= 1 - power
        for i in range(len(zs)):
            sums[i] += prod[i]

    var u = unfold(g, r)
    var edges = 0
    for e in seen_edge:
        if e:
            edges += 1
    var want = 0
    for a in range(u.graph.size()):
        for b in u.graph.adj[a]:
            if u.depth[b] == u.depth[a] + 1:
                want += 1
                if not seen_edge[(u.depth[a] * n + u.vertex[a]) * n + u.vertex[b]]:
                    raise Error(name + ": an edge of U is in no orbit")
    if edges != want:
        raise Error(name + ": orbits and U differ")

    var law = law_of(g, r, 0.0)
    var worst = 0.0
    for i in range(len(visits)):
        worst = max(worst, abs(Float64(visits[i]) / Float64(total) - law.p[i]))
    for i in range(len(zs)):
        var m = List[List[Float64]]()
        for a in range(n):
            var row = List[Float64](length=n, fill=0.0)
            row[a] = 1
            for b in choice[a]:
                row[b] -= zs[i] / Float64(len(choice[a]))
            m.append(row^)
        worst = max(worst, abs(det(m^) - sums[i] / Float64(total)))
    if worst > 1e-9:
        raise Error(name + ": law or determinant differs by " + String(worst))
    print(name, "  |F| =", total, "  orbit edges = edges of U =", edges, "  law, det: ok")


def degrees_and_depth(g: Graph, depth: List[Int], alive: List[Bool]) raises:
    """The simple random walk on G_k; stationary weight is the degree."""
    var most = 0
    var twice = 0
    var at_depth = 0.0
    var at_dead = 0.0
    var dead = 0
    for v in range(g.size()):
        var deg = len(g.adj[v])
        most = max(most, deg)
        twice += deg
        at_depth += Float64(deg * depth[v])
        var down = 0
        for u in g.adj[v]:
            if depth[u] == depth[v] + 1:
                down += 1
        if not alive[v]:
            dead += 1
            at_dead += Float64(deg)
            if down != 0:
                raise Error("a dead node with a child")
        elif down < deg - down:
            raise Error("an alive node with more parents than children")
    if twice == 0:
        return
    print(
        "    walk on G: max degree", most, " mean", Float64(twice) / Float64(g.size()),
        " dead nodes", dead, "of", g.size(), " time on dead", at_dead / Float64(twice),
        " mean depth", at_depth / Float64(twice),
    )


def merged(g: Graph, r: Int, law: Law, samples: Int) -> Float64:
    """The walk on U that at (v, d) is still going with chance q/p, then steps
    uniformly in N[v]. Returns the share of runs that are no lasso of G: a lasso
    stops exactly when it first repeats a vertex, and these runs go on after a
    repeat or stop before one."""
    var n = g.size()
    var bad = 0
    for _ in range(samples):
        var used = List[Bool](length=n, fill=False)
        var v = r
        var d = 0
        used[r] = True
        var repeated = False
        while True:
            var i = d * n + v
            if law.p[i] <= 0 or random_float64() * law.p[i] >= law.q[i]:
                if not repeated:
                    bad += 1
                break
            if repeated:
                bad += 1
                break
            var k = Int(random_si64(0, Int64(len(g.adj[v]))))
            if k < len(g.adj[v]):
                v = g.adj[v][k]
            d += 1
            if used[v]:
                repeated = True
            used[v] = True
    return Float64(bad) / Float64(samples)


def main() raises:
    seed(1)
    var names: List[String] = ["0^w", "01^w", "(01)^w"]
    var steps: List[List[String]] = [
        ["0", "00", "000", "0000", "00000", "000000"],
        ["0", "01", "011", "0111", "01111", "011111"],
        ["0", "01", "010", "0101", "01010", "010101"],
    ]
    for h in range(3):
        var roots = List[String]()
        for i in range(5):
            roots.append(steps[h][i])
        var graphs = history(roots)
        print("history", names[h])
        for k in range(6):
            var g = graphs[k].graph()
            var r = graphs[k].find(steps[h][k])
            var delta = 0
            for v in range(g.size()):
                delta = max(delta, len(g.adj[v]))
            if k < 4:
                check_functions("  G" + String(k + 1), g, r)
            var law = law_of(g, r, 1e-11)
            # A branch of weight w adds at most w (1 + (delta + 1) / 2) to E[tau].
            var above = law.tau + law.cut * (1 + Float64(delta + 1) / 2)
            var line = "  G" + String(k + 1) + " nodes " + String(g.size())
            line += "  E[tau] in [" + String(law.tau) + ", " + String(above) + "]"
            line += "  P(stops by staying) " + String(law.stay)
            line += "  common prefix " + String(law.same)
            var meet = 0.0
            var nodes = 0
            for i in range(g.size(), len(law.p)):
                meet += law.p[i] * law.p[i]
                if law.p[i] > 0:
                    nodes += 1
            line += "  common nodes " + String(meet)
            print(line)
            var tails = String("    P(tau > d), d = 1, 2, 4, 8, 16, 32:")
            for d in [1, 2, 4, 8, 16, 32]:
                tails += " " + String(law.tail[d] if d < len(law.tail) else 0.0)
            print(tails)
            degrees_and_depth(g, graphs[k].depth, graphs[k].alive)
            if k > 0:
                var samples = 1000000
                var share = merged(g, r, law, samples)
                var se = sqrt(share * (1 - share) / Float64(samples))
                print("    merged walk on U(G) that is no lasso of G:", share, "+-", se)
