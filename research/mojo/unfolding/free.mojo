"""Causal pasts in the unconstrained lattice (docs/rule/proofs.md): no walk is
ever stopped by a repeat (lattice.mojo, docs/rule/lattice.md).

A walk on G_k may then pad its path with stays, so (u, d) is a node of G_(k+1)
exactly when d is at least the distance of u from the root, and that distance is
`lattice.distance` on depth words: no search is needed. The atoms are edges,
jumps and nodes reached, and the circuit is as large as the part of the graphs
the walk's past can touch.
"""

from std.random import random_ui64

from unfolding.horn import Program
from unfolding.lattice import distance
from unfolding.total import list_text


struct Lattice(Movable):
    """The Horn program of one walk. A node is its label, a word of times."""

    var program: Program
    var goals: List[Int]
    var names: List[String]
    var roots: List[List[Int]]
    """`roots[k]`: the node G_(k+1) starts at; G_1's is []."""
    var _ids: Dict[String, Int]

    def __init__(out self, walk: List[List[Int]]) raises:
        """For the walk that passes these labels, starting at []."""
        self.program = Program()
        self.goals = List[Int]()
        self.names = List[String]()
        self.roots = [List[Int]()]
        self._ids = Dict[String, Int]()
        for i in range(1, len(walk)):
            if len(walk[i]) > len(walk[i - 1]):
                self.roots.append(walk[i].copy())
        self.goals.append(self._jump(0))
        var k = 0
        for i in range(1, len(walk)):
            if len(walk[i]) > k:
                k = len(walk[i])
                self.goals.append(self._jump(k))
            else:
                self.goals.append(self._edge(walk[i - 1], walk[i]))

    def _new(mut self, var name: String, var clauses: List[List[Int]], counted: Bool) -> Int:
        var a = self.program.add(clauses^, counted)
        self._ids[name] = a
        self.names.append(name^)
        return a

    def depth(self, x: List[Int]) -> Int:
        """How far down G_(len(x)+1) the node x is."""
        var k = len(x)
        return x[k - 1] - self.roots[k][k - 1] if k else 0

    def has(self, u: List[Int], d: Int) -> Bool:
        """Whether (u, d) is a node: d steps from the root of G_(len(u)+2) on
        G_(len(u)+1) reach u."""
        var k = len(u)
        var root = self.roots[k + 1].copy()
        _ = root.pop()
        var here = List[Int](capacity=k)
        var there = List[Int](capacity=k)
        for i in range(k):
            var top = self.roots[i + 1][i]
            here.append(u[i] - top)
            there.append(root[i] - top)
        return d >= distance(there, here)

    def before(self, x: List[Int]) -> List[List[Int]]:
        """The neighbours of x in its graph that are one time earlier."""
        var out = List[List[Int]]()
        var k = len(x)
        var d = self.depth(x)
        if d == 0:
            return out^
        var u = x.copy()
        _ = u.pop()
        for w in self.closed(u):
            if self.has(w, d - 1):
                var y = w.copy()
                y.append(x[k - 1] - 1)
                out.append(y^)
        return out^

    def closed(self, x: List[Int]) -> List[List[Int]]:
        """x and its neighbours in its graph."""
        var out = self.before(x)
        out.append(x.copy())
        if not x:
            return out^
        var u = x.copy()
        var t = u.pop()
        for w in self.closed(u):
            var y = w.copy()
            y.append(t + 1)
            out.append(y^)
        return out^

    def _jump(mut self, k: Int) raises -> Int:
        """The jump into G_(k+1)."""
        var name = String("jump into G", k + 1)
        if name in self._ids:
            return self._ids[name]
        var clauses = List[List[Int]]()
        if k == 0:
            clauses.append(List[Int]())
        else:
            var v = self.roots[k].copy()
            _ = v.pop()
            clauses.append([self._reached(v)])
        return self._new(name^, clauses^, True)

    def _reached(mut self, x: List[Int]) raises -> Int:
        """That a walk has stood at x."""
        var name = String("at ", list_text(x))
        if name in self._ids:
            return self._ids[name]
        var clauses = List[List[Int]]()
        if x == self.roots[len(x)]:
            clauses.append([self._jump(len(x))])
        else:
            for p in self.before(x):
                clauses.append([self._edge(p, x)])
        return self._new(name^, clauses^, False)

    def _edge(mut self, a: List[Int], b: List[Int]) raises -> Int:
        """The edge from a down to b."""
        var name = list_text(a) + list_text(b)
        if name in self._ids:
            return self._ids[name]
        var body: List[Int] = [self._reached(a)]
        var u = a.copy()
        var w = b.copy()
        _ = u.pop()
        _ = w.pop()
        if u != w:
            if u[len(u) - 1] > w[len(w) - 1]:
                swap(u, w)
            body.append(self._edge(u, w))
        var clauses = List[List[Int]]()
        clauses.append(body^)
        return self._new(name^, clauses^, True)

    def events(self) -> Int:
        var out = 0
        for c in self.program.counted:
            out += Int(c)
        return out


def random_lattice_walk(moves: Int) raises -> List[List[Int]]:
    """The labels of a walk that no repeat stops: every step of its graph, and
    the jump, equally likely. A node of G_(k+1) has up to 2^(k+1) - 1 steps,
    so graphs are rarely left once there are many of them."""
    var out: List[List[Int]] = [List[Int]()]
    var lattice = Lattice(out)
    var x = List[Int]()
    for t in range(1, moves + 1):
        var open = List[List[Int]]()
        if x:
            var u = x.copy()
            _ = u.pop()
            open = lattice.closed(u)
        var i = Int(random_ui64(0, UInt64(len(open))))
        if i < len(open):
            x = open[i].copy()
            x.append(t)
        else:
            x.append(t)
            lattice.roots.append(x.copy())
        out.append(x.copy())
    return out^
