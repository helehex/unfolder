"""Causal pasts of a walk as proofs in a Horn program, with no graph built whole
(docs/rule/proofs.md).

An atom is an event: an edge of a graph of the walk's history, or a jump into
one. A clause reads "this event can happen if all of these have":

    edge (u, d) - (w, d+1) of G_(k+1)  <-  the jump into G_(k+1)
                                         and the edge u w of G_k, unless u = w
                                         and, for ONE path of length d to u in G_k,
                                             its steps in G_(k+1) and the edges of G_k it crosses
    jump into G_(k+2)                  <-  the jump into G_(k+1), and ONE step into its root

A causal past of the walk is a smallest set holding its moves in which every
atom has a clause with its body inside the set. Clauses are made only for atoms
asked about, and the graphs are looked up with the lazy walker.

With `lifts` off, a path asks only for the edges it crosses, not for its own steps
in G_(k+1): the pasts are then the minimal enablings.
"""

from std.random import random_ui64

from unfolding.horn import Program
from unfolding.lazy import Walker, _Level
from unfolding.total import list_text
from unfolding.zdd import Families, EMPTY, NONE


def random_choices(moves: Int) raises -> List[Int]:
    """A walk, every open move equally likely, as the move taken each time."""
    var w = Walker()
    var out = List[Int]()
    for _ in range(moves):
        var open = w.moves()
        var i = Int(random_ui64(0, UInt64(len(open))))
        w.take(open, i)
        out.append(i)
    return out^


struct Pasts(Movable):
    """All the causal pasts of a walk: what each holds, and the family of what
    else one holds."""

    var must: List[Int]
    var families: Families
    var root: Int

    def __init__(out self, var families: Families):
        self.must = List[Int]()
        self.families = families^
        self.root = EMPTY

    def count(self) raises -> Int:
        return self.families.count(self.root)

    def may(self) raises -> List[Int]:
        """The atoms in some past and not in all."""
        var seen = Dict[Int, Bool]()
        var out = List[Int]()
        for n in self.families.nodes(self.root):
            var x = self.families.var_[n] & 0xFFFFFFFF
            if x not in seen:
                seen[x] = True
                out.append(x)
        return out^


struct Proofs(Movable):
    var walker: Walker
    """The graphs of the walk's history: `levels[k]` is G_(k+1)."""
    var lifts: Bool
    var level: List[Int]
    """Each atom's graph: k for G_(k+1)."""
    var tail: List[Int]
    """An edge's earlier end, a node of that graph; -1 for a jump."""
    var head: List[Int]
    """An edge's later end; 0 for a jump."""
    var moves: List[Int]
    """The walk's atoms: the jump onto G_1, then one for each move."""
    var _ids: Dict[String, Int]
    var _bodies: Dict[Int, List[List[Int]]]

    def __init__(out self, var walker: Walker, choices: List[Int], lifts: Bool = True) raises:
        """The walk that takes `choices[i]` among `moves()` at move i + 1,
        starting from the fresh walker given."""
        self.walker = walker^
        self.lifts = lifts
        self.level = List[Int]()
        self.tail = List[Int]()
        self.head = List[Int]()
        self.moves = List[Int]()
        self._ids = Dict[String, Int]()
        self._bodies = Dict[Int, List[List[Int]]]()

        # walk first, noting each move; atoms need the graph the last move is in
        var graph = List[Int]()  # the graph each move's event is in
        var below: List[Int] = [0]  # the node of G_(graph) each move reaches
        var jumped = List[Bool]()
        for choice in choices:
            var had = len(self.walker.levels)
            var started = len(self.walker.path) > 0
            var open = self.walker.moves()
            self.walker.take(open, choice)
            graph.append(len(self.walker.levels))
            jumped.append(not started or len(self.walker.levels) > had)
            below.append(self.walker.path[len(self.walker.path) - 1])
        var top = len(self.walker.levels) - 1
        self.walker.levels[top].root = self.walker.path[0] if self.walker.path else 0
        self.walker.levels.append(_Level())

        self.moves.append(self.atom(0, -1, 0))
        for i in range(len(choices)):
            var k = graph[i]
            if jumped[i]:
                self.moves.append(self.atom(k, -1, 0))
            else:
                var a = self.walker._node(k, below[i], i)
                var b = self.walker._node(k, below[i + 1], i + 1)
                self.moves.append(self.atom(k, a, b))

    # ---- atoms ----------------------------------------------------------------

    def atom(mut self, k: Int, tail: Int, head: Int) raises -> Int:
        var key = String(k, " ", tail, " ", head)
        if key not in self._ids:
            self._ids[key] = len(self.level)
            self.level.append(k)
            self.tail.append(tail)
            self.head.append(head)
        return self._ids[key]

    def jump(self, x: Int) -> Bool:
        return self.tail[x] < 0

    def _top(self, k: Int) -> Int:
        """The time of the root of G_(k+1)."""
        if k == 0:
            return 0
        return self.walker.levels[k - 1].time[self.walker.levels[k - 1].root] + 1

    def time(self, x: Int) -> Int:
        """When the event happens at the earliest: every cause is earlier."""
        var k = self.level[x]
        return self._top(k) if self.jump(x) else self.walker.levels[k].time[self.head[x]]

    def _edge(mut self, k: Int, a: Int, b: Int) raises -> Int:
        """The atom of the edge a b of G_(k+1), either way round."""
        if self.walker.levels[k].time[a] > self.walker.levels[k].time[b]:
            return self.atom(k, b, a)
        return self.atom(k, a, b)

    def _walked(mut self, x: Int) raises -> Int:
        """The edge of the graph before that an edge walks, or -1 for a stay."""
        var k = self.level[x]
        var u = self.walker.levels[k].below[self.tail[x]]
        var w = self.walker.levels[k].below[self.head[x]]
        return -1 if u == w else self._edge(k - 1, u, w)

    def label(self, k: Int, var v: Int) -> List[Int]:
        """A node of G_(k+1), as its list of times."""
        var out = List[Int]()
        var i = k
        while i > 0:
            out.append(self.walker.levels[i].time[v])
            v = self.walker.levels[i].below[v]
            i -= 1
        out.reverse()
        return out^

    def name(self, x: Int) raises -> String:
        var k = self.level[x]
        if self.jump(x):
            return String("jump into G", k + 1)
        return list_text(self.label(k, self.tail[x])) + list_text(self.label(k, self.head[x]))

    # ---- clauses --------------------------------------------------------------

    def _paths(
        mut self, k: Int, v: Int, target: Int, left: Int, mut path: List[Int],
        mut body: List[Int], mut out: List[List[Int]], within: Dict[Int, Bool],
        banned: Int, mut known: Dict[Int, Bool], first: Bool,
    ) raises:
        """Extends the path of G_k (level k - 1) at v to `target`, `left` steps
        more, adding to `body` what each step asks of level k and the one before.
        Only atoms in `within` are used, if it is not empty; only atoms derivable
        without `banned`, if that is one. Stops at one path if `first`."""
        var g = k - 1
        if left == 0:
            if v == target:
                out.append(body.copy())
            return
        if v == target or self.walker._apart(g, v, target) > left:
            return
        var near = self.walker.neighbours(g, v)
        for w in near:
            if w in path:
                continue
            var mark = len(body)
            var crossed = self._edge(g, v, w)
            var ask: List[Int] = [crossed]
            if self.lifts:
                var at = self._top(k) + len(path) - 1
                var a = self.walker._node(k, v, at)
                var b = self.walker._node(k, w, at + 1)
                ask.append(self.atom(k, a, b))
            var open = True
            for y in ask:
                if within and y not in within:
                    open = False
                elif banned >= 0 and y == banned:
                    open = False
            if open and banned >= 0:
                open = self._derivable(crossed, banned, known)
            if not open:
                continue
            for y in ask:
                if y not in body:
                    body.append(y)
            path.append(w)
            self._paths(k, w, target, left - 1, path, body, out, within, banned, known, first)
            _ = path.pop()
            body.shrink(mark)
            if first and out:
                return

    def _ways(
        mut self, x: Int, within: Dict[Int, Bool], banned: Int,
        mut known: Dict[Int, Bool], first: Bool,
    ) raises -> List[List[Int]]:
        """The bodies of the clauses of x, restricted as in `_paths`."""
        var out = List[List[Int]]()
        var k = self.level[x]
        var body = List[Int]()

        if k == 0:  # the jump from nothing onto G_1
            out.append(body^)
            return out^
        var before = self.atom(k - 1, -1, 0)
        var ask: List[Int] = [before if self.jump(x) else self.atom(k, -1, 0)]
        if not self.jump(x):
            var walked = self._walked(x)
            if walked >= 0:
                ask.append(walked)
        for y in ask:
            if within and y not in within:
                return out^
            if banned >= 0 and not self._derivable(y, banned, known):
                return out^

        if self.jump(x):
            var root = self.walker.levels[k - 1].root
            if self.walker.levels[k - 1].time[root] == self._top(k - 1):
                out.append(ask^)  # from a root: its graph is enough
                return out^
            var near = self.walker.neighbours(k - 1, root)
            for p in near:
                if self.walker.levels[k - 1].time[p] + 1 != self.walker.levels[k - 1].time[root]:
                    continue
                var y = self.atom(k - 1, p, root)
                if within and y not in within:
                    continue
                if banned >= 0 and not self._derivable(y, banned, known):
                    continue
                var way = ask.copy()
                way.append(y)
                out.append(way^)
                if first:
                    break
            return out^

        var u = self.walker.levels[k].below[self.tail[x]]
        var d = self.walker.levels[k].time[self.tail[x]] - self._top(k)
        var start = self.walker.levels[k - 1].root
        var path: List[Int] = [start]
        self._paths(k, start, u, d, path, ask, out, within, banned, known, first)
        return out^

    def ways(mut self, x: Int) raises -> List[List[Int]]:
        """Every clause of x: the bodies, any one of which allows it."""
        if x not in self._bodies:
            var known = Dict[Int, Bool]()
            self._bodies[x] = self._ways(x, Dict[Int, Bool](), -1, known, False)
        return self._bodies[x].copy()

    def supported(mut self, x: Int, within: Dict[Int, Bool]) raises -> Bool:
        """Whether some clause of x has its body inside `within`."""
        var known = Dict[Int, Bool]()
        return Bool(self._ways(x, within, -1, known, True))

    def _derivable(mut self, x: Int, banned: Int, mut known: Dict[Int, Bool]) raises -> Bool:
        """Whether x can happen at all in a history that never does `banned`."""
        if x == banned:
            return False
        # causes are earlier, so nothing as early as `banned` can have needed it
        if self.time(x) <= self.time(banned):
            return True
        if x not in known:
            known[x] = Bool(self._ways(x, Dict[Int, Bool](), banned, known, True))
        return known[x]

    # ---- pasts ----------------------------------------------------------------

    def _in_time(self, set: List[Int]) -> List[Int]:
        """The atoms, causes first."""
        var keys = List[Int]()
        for x in set:
            keys.append((self.time(x) << 32) + x)
        sort(keys)
        var out = List[Int]()
        for key in keys:
            out.append(key & 0xFFFFFFFF)
        return out^

    def _closure(mut self, set: List[Int], without: Int) raises -> Dict[Int, Bool]:
        """What the set can still do without one atom: causes are earlier, so one
        pass in time does it."""
        var kept = Dict[Int, Bool]()
        for x in self._in_time(set):
            if x == without:
                continue
            # an empty `within` means no restriction, and only the start needs none
            if self.level[x] == 0 or (kept and self.supported(x, kept)):
                kept[x] = True
        return kept^

    def one(mut self) raises -> List[Int]:
        """One causal past: a first proof of each atom, then trimmed until nothing
        can be left out (deletion, as for a minimal unsatisfiable core)."""
        var has = Dict[Int, Bool]()
        var set = List[Int]()
        var open = self.moves.copy()
        while open:
            var x = open.pop()
            if x in has:
                continue
            has[x] = True
            set.append(x)
            var known = Dict[Int, Bool]()
            var way = self._ways(x, Dict[Int, Bool](), -1, known, True)
            for y in way[0]:
                open.append(y)

        var order = self._in_time(set)
        order.reverse()
        for x in order:
            if x not in has or x in self.moves:
                continue
            var kept = self._closure(set, x)
            var whole = True
            for m in self.moves:
                whole = whole and m in kept
            if whole:
                set = List[Int]()
                for y in kept:
                    set.append(y)
                has = kept^
        return self._in_time(set)

    def necessary(mut self, past: List[Int]) raises -> List[Int]:
        """The atoms in every causal past: those of one past without which some
        move cannot be derived at all."""
        var out = List[Int]()
        for x in past:
            var must = x in self.moves
            if not must:
                # what this past still does without x needs no search
                var known = self._closure(past, x)
                for m in self.moves:
                    if not self._derivable(m, x, known):
                        must = True
                        break
            if must:
                out.append(x)
        return out^

    def pasts(mut self, limit: Int = 4_000_000) raises -> Pasts:
        """Every causal past at once, as a provenance circuit compiled into a
        family of sets. What all pasts hold is found first; only what they
        choose between is stored. Raises past `limit` diagram nodes."""
        var out = Pasts(Families(limit))
        out.must = self.necessary(self.one())
        var sure = Dict[Int, Bool]()
        for x in out.must:
            sure[x] = True
        var made = Dict[Int, Int]()
        # every atom in all pasts needs a clause: and over them all
        for x in self._in_time(out.must):
            out.root = out.families.both(out.root, self._clauses(x, sure, made, out.families))
        return out^

    def _variable(self, x: Int) -> Int:
        """Effects nearer the top of the diagram: on walks tried, the smaller of
        the two orders in time."""
        return ((0xFFFFFF - self.time(x)) << 32) + x

    def _clauses(
        mut self, x: Int, sure: Dict[Int, Bool], mut made: Dict[Int, Int],
        mut families: Families,
    ) raises -> Int:
        """The smallest sets of atoms, beyond those sure, that give x one of its
        clauses, all that they need included."""
        var bodies = List[List[Int]]()
        for way in self.ways(x):
            var rest = List[Int]()
            for y in way:
                if y not in sure:
                    rest.append(y)
            if not rest:
                return EMPTY  # a clause that costs nothing absorbs the others
            bodies.append(rest^)
        var any = NONE
        for body in bodies:
            var all_ = EMPTY
            for y in self._in_time(body):
                if y not in made:
                    var needs = self._clauses(y, sure, made, families)
                    made[y] = families.both(families.single(self._variable(y)), needs)
                all_ = families.both(all_, made[y])
            any = families.either(any, all_)
        return any

    def all(mut self, mut complete: Bool, limit: Int = 100_000) raises -> List[List[Int]]:
        """Every causal past, listed: at most `limit` of them, else `complete`
        is left False."""
        var family = self.pasts()
        complete = family.count() <= limit
        var out = List[List[Int]]()
        for extra in family.families.sets(family.root, limit):
            var past = family.must.copy()
            for v in extra:
                past.append(v & 0xFFFFFFFF)
            out.append(self._in_time(past))
        return out^

    def circuit(mut self, mut goals: List[Int]) raises -> Tuple[Program, List[Int]]:
        """The clauses reachable back from the moves, as a program, with the
        atom each of its atoms stands for. `goals` gets the moves' numbers in it."""
        var program = Program()
        var atoms = List[Int]()
        var number = Dict[Int, Int]()
        for m in self.moves:
            self._add(m, program, atoms, number)
            goals.append(number[m])
        return (program^, atoms^)

    def _add(
        mut self, x: Int, mut program: Program, mut atoms: List[Int],
        mut number: Dict[Int, Int],
    ) raises:
        if x in number:
            return
        var clauses = List[List[Int]]()
        for way in self.ways(x):
            var body = List[Int]()
            for y in way:
                self._add(y, program, atoms, number)
                body.append(number[y])
            clauses.append(body^)
        number[x] = program.add(clauses^)
        atoms.append(x)

    def proof(mut self, past: List[Int]) raises -> List[List[Int]]:
        """For each atom of a causal past, in its order, one clause inside it."""
        var has = Dict[Int, Bool]()
        for x in past:
            has[x] = True
        var out = List[List[Int]]()
        for x in past:
            var known = Dict[Int, Bool]()
            var way = self._ways(x, has, -1, known, True)
            if not way:
                raise Error(self.name(x) + " is not supported")
            out.append(way[0].copy())
        return out^
