"""Orders and vertex orbits of colour-preserving automorphism groups.

Method: collapse twins (same colour, same neighbours), which can be permuted
freely, then apply orbit-stabiliser to the quotient, using colour refinement
with backtracking to find each automorphism. Exact, no hashing of graphs.
"""

from .graph import Graph


struct Order(Copyable, Movable):
    """A group order, kept as prime exponents so it cannot overflow."""

    var exps: Dict[Int, Int]

    def __init__(out self):
        self.exps = Dict[Int, Int]()

    def times(mut self, var m: Int) raises:
        var p = 2
        while m > 1:
            while m % p == 0:
                self.exps[p] = self.exps.get(p, 0) + 1
                m //= p
            p += 1

    def times(mut self, other: Order) raises:
        for e in other.exps.items():
            self.exps[e.key] = self.exps.get(e.key, 0) + e.value

    def equals(self, other: Order) raises -> Bool:
        if len(self.exps) != len(other.exps):
            return False
        for e in self.exps.items():
            if other.exps.get(e.key, 0) != e.value:
                return False
        return True

    def log2_floor(self) raises -> Int:
        var bits = 0.0
        for e in self.exps.items():
            var x = e.key
            var lg = 0.0
            var y = Float64(x)
            while y >= 2.0:
                y /= 2.0
                lg += 1.0
            var f = 0.5
            for _ in range(20):
                y *= y
                if y >= 2.0:
                    y /= 2.0
                    lg += f
                f /= 2.0
            bits += lg * Float64(e.value)
        return Int(bits + 1e-6)


def _sorted_ints(var xs: List[Int]) -> List[Int]:
    sort(xs)
    return xs^


def _mix(x: Int) -> UInt64:
    """SplitMix64 finaliser."""
    var z = UInt64(x) + 0x9E3779B97F4A7C15
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9
    z = (z ^ (z >> 27)) * 0x94D049BB133111EB
    return z ^ (z >> 31)


def _refine(g: Graph, mut a: List[Int], mut b: List[Int]) raises -> Bool:
    """Refine colourings a and b together. False if they cannot correspond.

    Signatures are hashed. A collision could only leave the partition coarser,
    and `_find` checks every automorphism it returns, so results stay exact.
    """
    var n = g.size()
    var classes = 0
    while True:
        var ids = Dict[UInt64, Int]()
        var count = List[Int]()
        var na = List[Int](length=n, fill=0)
        var nb = List[Int](length=n, fill=0)
        for side in range(2):
            for v in range(n):
                var key = _mix(a[v] if side == 0 else b[v]) * 0xD6E8FEB86659FD93
                for w in g.adj[v]:
                    key += _mix(a[w] if side == 0 else b[w])
                var id = ids.get(key, -1)
                if id < 0:
                    id = len(count)
                    ids[key] = id
                    count.append(0)
                if side == 0:
                    na[v] = id
                    count[id] += 1
                else:
                    nb[v] = id
                    count[id] -= 1
        for c in count:
            if c != 0:
                return False
        a = na^
        b = nb^
        if len(count) == classes:
            return True
        classes = len(count)


def _target_class(colours: List[Int]) -> Int:
    """The smallest colour class with two or more members, or -1."""
    var n = len(colours)
    var size = List[Int](length=2 * n + 1, fill=0)
    for c in colours:
        size[c] += 1
    var best = -1
    for c in range(len(size)):
        if size[c] > 1 and (best < 0 or size[c] < size[best]):
            best = c
    return best


def _find(g: Graph, var a: List[Int], var b: List[Int], mut out: List[Int]) raises -> Bool:
    """An automorphism taking colouring a to colouring b, written to `out`."""
    var from_colours = a.copy()
    var to_colours = b.copy()
    if not _refine(g, a, b):
        return False
    var n = g.size()
    var c = _target_class(a)
    if c < 0:
        var spot = List[Int](length=2 * n + 1, fill=-1)
        for v in range(n):
            spot[b[v]] = v
        out = List[Int](length=n, fill=0)
        for v in range(n):
            out[v] = spot[a[v]]
        for v in range(n):
            if from_colours[v] != to_colours[out[v]]:
                return False
            for w in g.adj[v]:
                if not g.has_edge(out[v], out[w]):
                    return False
        return True
    var x = 0
    while a[x] != c:
        x += 1
    for y in range(n):
        if b[y] == c:
            var a2 = a.copy()
            var b2 = b.copy()
            a2[x] = 2 * n
            b2[y] = 2 * n
            if _find(g, a2^, b2^, out):
                return True
    return False


def _root(mut parent: List[Int], var x: Int) -> Int:
    while parent[x] != x:
        parent[x] = parent[parent[x]]
        x = parent[x]
    return x


def _search_order(g: Graph, var colours: List[Int], mut gens: List[List[Int]]) raises -> Order:
    """|Aut| by orbit-stabiliser along a chain of individualised vertices."""
    var n = g.size()
    var order = Order()
    var same = colours.copy()
    _ = _refine(g, colours, same)
    while True:
        var c = _target_class(colours)
        if c < 0:
            return order^
        var v = 0
        while colours[v] != c:
            v += 1
        var parent = List[Int]()
        for i in range(n):
            parent.append(i)
        for w in range(v + 1, n):
            if colours[w] != c or _root(parent, w) == _root(parent, v):
                continue
            var a = colours.copy()
            var b = colours.copy()
            a[v] = 2 * n
            b[w] = 2 * n
            var perm = List[Int]()
            if _find(g, a^, b^, perm):
                gens.append(perm.copy())
                for i in range(n):
                    var p = _root(parent, i)
                    var q = _root(parent, perm[i])
                    parent[p] = q
        var orbit = 0
        for w in range(n):
            if colours[w] == c and _root(parent, w) == _root(parent, v):
                orbit += 1
        order.times(orbit)
        colours[v] = 2 * n
        var again = colours.copy()
        _ = _refine(g, colours, again)


@fieldwise_init
struct Symmetry(Movable):
    var twins: Order
    """Order of the group generated by swaps of twin vertices."""
    var rest: Order
    """Order of the automorphism group of the twin quotient."""
    var block: List[Int]
    """The twin class of each vertex."""
    var gens: List[List[Int]]
    """Generators of the quotient's automorphism group, on twin classes."""

    def order(self) raises -> Order:
        var total = self.twins.copy()
        total.times(self.rest)
        return total^


def symmetry(g: Graph, colours: List[Int]) raises -> Symmetry:
    """Automorphisms of g that preserve `colours` (small non-negative ints)."""
    var n = g.size()
    var ids = Dict[String, Int]()
    var block = List[Int](length=n, fill=0)
    var first = List[Int]()
    var members = List[Int]()
    for v in range(n):
        var near = _sorted_ints(g.adj[v].copy())
        var key = String(colours[v])
        for w in near:
            key += ","
            key += String(w)
        if key in ids:
            block[v] = ids[key]
        else:
            block[v] = len(first)
            ids[key] = len(first)
            first.append(v)
            members.append(0)
        members[block[v]] += 1

    var m = len(first)
    var q = Graph(m)
    for i in range(m):
        var done = List[Bool](length=m, fill=False)
        for w in g.adj[first[i]]:
            var j = block[w]
            if not done[j]:
                done[j] = True
                q.adj[i].append(j)

    var names = Dict[String, Int]()
    var qc = List[Int]()
    for i in range(m):
        var key = String(colours[first[i]]) + "," + String(members[i])
        if key not in names:
            names[key] = len(names)
        qc.append(names[key])

    var twins = Order()
    for i in range(m):
        for k in range(2, members[i] + 1):
            twins.times(k)
    var gens = List[List[Int]]()
    var rest = _search_order(q, qc^, gens)
    return Symmetry(twins^, rest^, block^, gens^)


def vertex_orbits(g: Graph) raises -> List[Int]:
    """One representative (the smallest) of each orbit of Aut(g) on vertices."""
    var n = g.size()
    var reps = List[Int]()
    var plain = List[Int](length=n, fill=0)
    for v in range(n):
        var found = False
        for u in reps:
            var a = plain.copy()
            var b = plain.copy()
            a[u] = 1
            b[v] = 1
            var perm = List[Int]()
            if _find(g, a^, b^, perm):
                found = True
                break
        if not found:
            reps.append(v)
    return reps^


def isomorphic(g: Graph, h: Graph) raises -> Bool:
    """True if two connected graphs are isomorphic. Exact.

    Searches the disjoint union for an automorphism that takes vertex 0 of g
    into h.
    """
    var n = g.size()
    if h.size() != n:
        return False
    var both = g.copy()
    for v in range(n):
        var row = List[Int](capacity=len(h.adj[v]))
        for w in h.adj[v]:
            row.append(n + w)
        both.adj.append(row^)
    var plain = List[Int](length=2 * n, fill=0)
    for w in range(n):
        var a = plain.copy()
        var b = plain.copy()
        a[0] = 1
        b[n + w] = 1
        var perm = List[Int]()
        if _find(both, a^, b^, perm):
            return True
    return False


def lift_generators(s: Symmetry) -> List[List[Int]]:
    """Generators on vertices: twin transpositions, then lifted quotient ones."""
    var n = len(s.block)
    var members = List[List[Int]]()
    for v in range(n):
        while len(members) <= s.block[v]:
            members.append(List[Int]())
        members[s.block[v]].append(v)
    var identity = List[Int]()
    for v in range(n):
        identity.append(v)
    var out = List[List[Int]]()
    for i in range(len(members)):
        for k in range(1, len(members[i])):
            var p = identity.copy()
            p[members[i][0]] = members[i][k]
            p[members[i][k]] = members[i][0]
            out.append(p^)
    for q in s.gens:
        var p = identity.copy()
        for i in range(len(members)):
            for k in range(len(members[i])):
                p[members[i][k]] = members[q[i]][k]
        out.append(p^)
    return out^
