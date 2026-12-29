"""Families of sets as zero-suppressed decision diagrams (Minato), kept to their
smallest sets: the free distributive lattice, or PosBool provenance.

A node (v, lo, hi) is the sets of lo, which leave v out, and v added to each set
of hi. Variables are any Ints, smaller nearer the top. Equal nodes are one node,
so shared parts of a family are stored once (Knuth, TAOCP 4A, 7.1.4).
"""

comptime NONE = 0
"""The family with no set in it."""
comptime EMPTY = 1
"""The family holding only the empty set."""
comptime _TOP = Int.max


struct Families(Movable):
    var var_: List[Int]
    var lo: List[Int]
    var hi: List[Int]
    var _unique: Dict[Tuple3, Int]
    var _memo: Dict[Tuple3, Int]
    var limit: Int
    """Raises once this many nodes are made."""

    def __init__(out self, limit: Int = 4_000_000):
        self.var_ = [_TOP, _TOP]
        self.lo = [0, 1]
        self.hi = [0, 0]
        self._unique = Dict[Tuple3, Int]()
        self._memo = Dict[Tuple3, Int]()
        self.limit = limit

    def _node(mut self, v: Int, lo: Int, hi: Int) raises -> Int:
        if hi == NONE:
            return lo
        var key = Tuple3(v, lo, hi)
        var found = self._unique.get(key)
        if found:
            return found.value()
        var n = len(self.var_)
        if n >= self.limit:
            raise Error("too many nodes")
        self.var_.append(v)
        self.lo.append(lo)
        self.hi.append(hi)
        self._unique[key] = n
        return n

    def single(mut self, v: Int) raises -> Int:
        """The family {{v}}."""
        return self._node(v, NONE, EMPTY)

    def _has_empty(self, var f: Int) -> Bool:
        while f > EMPTY:
            f = self.lo[f]
        return f == EMPTY

    def without_supersets(mut self, f: Int, g: Int) raises -> Int:
        """The sets of f that hold no set of g."""
        if g == NONE:
            return f
        if f == NONE or g == EMPTY or f == g:
            return NONE
        if f == EMPTY:
            return NONE if self._has_empty(g) else EMPTY
        var key = Tuple3(0, f, g)
        var found = self._memo.get(key)
        if found:
            return found.value()
        var v = self.var_[f]
        var w = self.var_[g]
        var out: Int
        if v < w:
            var lo = self.without_supersets(self.lo[f], g)
            var hi = self.without_supersets(self.hi[f], g)
            out = self._node(v, lo, hi)
        elif w < v:
            out = self.without_supersets(f, self.lo[g])
        else:
            var lo = self.without_supersets(self.lo[f], self.lo[g])
            var hi = self.without_supersets(self.hi[f], self.hi[g])
            out = self._node(v, lo, self.without_supersets(hi, self.lo[g]))
        self._memo[key] = out
        return out

    def either(mut self, f: Int, g: Int) raises -> Int:
        """Or: the smallest sets of f and g together."""
        if f == NONE or f == g:
            return g
        if g == NONE:
            return f
        if f == EMPTY or g == EMPTY:
            return EMPTY
        var key = Tuple3(1, min(f, g), max(f, g))
        var found = self._memo.get(key)
        if found:
            return found.value()
        var v = min(self.var_[f], self.var_[g])
        var f0 = self.lo[f] if self.var_[f] == v else f
        var f1 = self.hi[f] if self.var_[f] == v else NONE
        var g0 = self.lo[g] if self.var_[g] == v else g
        var g1 = self.hi[g] if self.var_[g] == v else NONE
        var lo = self.either(f0, g0)
        var hi = self.either(f1, g1)
        var out = self._node(v, lo, self.without_supersets(hi, lo))
        self._memo[key] = out
        return out

    def both(mut self, f: Int, g: Int) raises -> Int:
        """And: the smallest unions of a set of f with a set of g."""
        if f == NONE or g == NONE:
            return NONE
        if f == EMPTY or f == g:
            return g
        if g == EMPTY:
            return f
        var key = Tuple3(2, min(f, g), max(f, g))
        var found = self._memo.get(key)
        if found:
            return found.value()
        var v = min(self.var_[f], self.var_[g])
        var f0 = self.lo[f] if self.var_[f] == v else f
        var f1 = self.hi[f] if self.var_[f] == v else NONE
        var g0 = self.lo[g] if self.var_[g] == v else g
        var g1 = self.hi[g] if self.var_[g] == v else NONE
        var lo = self.both(f0, g0)
        var hi = self.both(f1, g1)
        hi = self.either(hi, self.both(f1, g0))
        hi = self.either(hi, self.both(f0, g1))
        var out = self._node(v, lo, self.without_supersets(hi, lo))
        self._memo[key] = out
        return out

    def count(self, f: Int) raises -> Int:
        """The sets in f, found without listing them; Int.max if more."""
        var seen = Dict[Int, Int]()
        return self._count(f, seen)

    def _count(self, f: Int, mut seen: Dict[Int, Int]) raises -> Int:
        if f <= EMPTY:
            return f
        if f not in seen:
            var a = self._count(self.lo[f], seen)
            var b = self._count(self.hi[f], seen)
            seen[f] = Int.max if a > Int.max - b else a + b
        return seen[f]

    def nodes(self, f: Int) raises -> List[Int]:
        """The inner nodes of the diagram of f."""
        var out = List[Int]()
        var seen = Dict[Int, Bool]()
        var open: List[Int] = [f]
        while open:
            var n = open.pop()
            if n <= EMPTY or n in seen:
                continue
            seen[n] = True
            out.append(n)
            open.append(self.lo[n])
            open.append(self.hi[n])
        return out^

    def sets(self, f: Int, limit: Int) -> List[List[Int]]:
        """Up to `limit` of the sets of f, each as its variables."""
        var out = List[List[Int]]()
        var set = List[Int]()
        self._sets(f, set, out, limit)
        return out^

    def _sets(self, f: Int, mut set: List[Int], mut out: List[List[Int]], limit: Int):
        if f == NONE or len(out) >= limit:
            return
        if f == EMPTY:
            out.append(set.copy())
            return
        self._sets(self.lo[f], set, out, limit)
        set.append(self.var_[f])
        self._sets(self.hi[f], set, out, limit)
        _ = set.pop()


@fieldwise_init
struct Tuple3(ImplicitlyCopyable, KeyElement):
    var a: Int
    var b: Int
    var c: Int
