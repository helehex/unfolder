"""Orders and vertex orbits of colour-preserving automorphism groups.

Method: collapse twins (same colour, same neighbours), which can be permuted
freely, then apply orbit-stabiliser to the quotient, using colour refinement
with backtracking to find each automorphism. Exact: nothing is hashed.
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


def _refine(g: Graph, mut a: List[Int], mut b: List[Int], fresh: Int = -1) -> Bool:
    """Colour refinement of a and b together: the coarsest equitable partition
    of two copies of g that respects the colours. False if some cell holds
    more vertices of one copy than of the other.

    Hopcroft's method: a cell that splits sends all its parts but the largest
    back to be split against, so the cost is O((n + m) log n). The first split
    is by degree, against all vertices at once (splitter -1). If a and b were
    equitable until the colour `fresh` was given to one vertex of each, only
    that cell need be split against.
    """
    var n = g.size()
    var total = 2 * n
    var top = 0
    for v in range(n):
        top = max(top, max(a[v], b[v]) + 1)

    # Cells are runs of `elem`; vertex v + n is v in the second copy.
    var elem = List[Int](length=total, fill=0)
    var pos = List[Int](length=total, fill=0)
    var cell = List[Int](length=total, fill=0)
    var first = List[Int](capacity=total)
    var size = List[Int](capacity=total)
    var balance = List[Int](length=top, fill=0)
    var at = List[Int](length=top, fill=0)
    for v in range(n):
        balance[a[v]] += 1
        balance[b[v]] -= 1
        at[a[v]] += 1
        at[b[v]] += 1
    var start = 0
    for c in range(top):
        if balance[c] != 0:
            return False
        var members = at[c]
        if members == 0:
            continue
        at[c] = len(first)
        first.append(start)
        size.append(members)
        start += members
    var marked = List[Int](length=total, fill=0)
    for v in range(total):
        var c = at[a[v] if v < n else b[v - n]]
        cell[v] = c
        pos[v] = first[c] + marked[c]
        elem[pos[v]] = v
        marked[c] += 1
    for c in range(len(first)):
        marked[c] = 0

    var queue: List[Int] = [at[fresh] if fresh >= 0 else -1]
    var queued = List[Bool](length=total, fill=False)
    if fresh >= 0:
        queued[at[fresh]] = True
    var count = List[Int](length=total, fill=0)
    var members = List[Int]()
    var touched = List[Int]()
    var hit = List[Int]()
    var part = List[Int]()
    var values = List[Int]()
    var tally = List[Int](length=total, fill=0)
    var head = 0
    # n cells, each balanced, is a matching of the copies: nothing left to split.
    while head < len(queue) and len(first) < n:
        var s = queue[head]
        head += 1
        members.clear()
        if s < 0:
            members.extend(Span(elem))
        else:
            queued[s] = False
            for k in range(first[s], first[s] + size[s]):
                members.append(elem[k])
        touched.clear()
        hit.clear()
        for v in members:
            var shift = 0 if v < n else n
            for u in g.adj[v - shift]:
                var w = u + shift
                if count[w] == 0:
                    hit.append(w)
                    var c = cell[w]
                    if marked[c] == 0:
                        touched.append(c)
                    # Move w to the back of its cell.
                    var to = first[c] + size[c] - 1 - marked[c]
                    var other = elem[to]
                    elem[pos[w]] = other
                    pos[other] = pos[w]
                    elem[to] = w
                    pos[w] = to
                    marked[c] += 1
                count[w] += 1
        for c in touched:
            var end = first[c] + size[c]
            var from_ = end - marked[c]
            var low = count[elem[from_]]
            var same = True
            for k in range(from_ + 1, end):
                if count[elem[k]] != low:
                    same = False
                    break
            if same and from_ == first[c]:
                marked[c] = 0
                continue
            if not same:
                # Group equal counts, in linear time and in no special order.
                part.clear()
                values.clear()
                for k in range(from_, end):
                    var v = elem[k]
                    part.append(v)
                    if tally[count[v]] == 0:
                        values.append(count[v])
                    tally[count[v]] += 1
                var next = from_
                for value in values:
                    var here = tally[value]
                    tally[value] = next
                    next += here
                for v in part:
                    var k = tally[count[v]]
                    tally[count[v]] = k + 1
                    elem[k] = v
                    pos[v] = k
                for value in values:
                    tally[value] = 0
            # The parts: the untouched vertices, then each count in turn.
            var made = len(first)
            var lo = first[c]
            var largest = c
            var longest = 0
            while lo < end:
                var hi = lo
                var value = count[elem[lo]]
                var excess = 0
                while hi < end and count[elem[hi]] == value:
                    excess += 1 if elem[hi] < n else -1
                    hi += 1
                if excess != 0:
                    return False
                var id = c
                if lo == first[c]:
                    size[c] = hi - lo
                else:
                    id = len(first)
                    first.append(lo)
                    size.append(hi - lo)
                    for k in range(lo, hi):
                        cell[elem[k]] = id
                if hi - lo > longest:
                    longest = hi - lo
                    largest = id
                lo = hi
            var was_queued = queued[c]
            for k in range(made - 1, len(first)):
                var id = c if k < made else k
                if not queued[id] and (was_queued or id != largest):
                    queue.append(id)
                    queued[id] = True
            marked[c] = 0
        for w in hit:
            count[w] = 0
        if s < 0:
            # Every cell is now stable against the whole, so one may be left out.
            var largest = 0
            for c in range(1, len(first)):
                if size[c] > size[largest]:
                    largest = c
            queue.clear()
            head = 0
            for c in range(len(first)):
                queued[c] = c != largest
                if queued[c]:
                    queue.append(c)

    for v in range(n):
        a[v] = cell[v]
        b[v] = cell[n + v]
    return True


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


def _find(
    g: Graph, var a: List[Int], var b: List[Int], mut out: List[Int], fresh: Int = -1
) -> Bool:
    """An automorphism taking colouring a to colouring b, written to `out`."""
    var from_colours = a.copy()
    var to_colours = b.copy()
    if not _refine(g, a, b, fresh):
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
            if _find(g, a2^, b2^, out, 2 * n):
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
            if _find(g, a^, b^, perm, 2 * n):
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
        _ = _refine(g, colours, again, 2 * n)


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


def vertex_orbits(g: Graph) raises -> List[Int]:
    """One representative (the smallest) of each orbit of Aut(g) on vertices.

    The orbits are those of the group generated by the generators that
    `symmetry` finds, so no further search is needed.
    """
    var n = g.size()
    var parent = List[Int]()
    for i in range(n):
        parent.append(i)
    for p in lift_generators(symmetry(g, List[Int](length=n, fill=0))):
        for i in range(n):
            var a = _root(parent, i)
            var b = _root(parent, p[i])
            # The smaller root stays, so each root is its orbit's smallest.
            parent[max(a, b)] = min(a, b)
    var reps = List[Int]()
    for i in range(n):
        if parent[i] == i:
            reps.append(i)
    return reps^
