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
the walk's moves lead back to, and the graphs are looked up with the lazy walker.
For all pasts the clauses become a circuit (`compile`) in which paths share
their beginnings; the past cones give what every past holds, and the rest is
compiled into a family of sets.

With `lifts` off, a path asks only for the edges it crosses, not for its own steps
in G_(k+1): the pasts are then the minimal enablings.
"""

from std.random import random_ui64

from unfolding.horn import Program
from unfolding.lazy import Walker, _Level
from unfolding.total import list_text
from unfolding.zdd import Families, Tuple3, EMPTY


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
    var event: Dict[Int, Int]
    """The event each variable of the family stands for, by its low 32 bits."""

    def __init__(out self, var families: Families):
        self.must = List[Int]()
        self.families = families^
        self.root = EMPTY
        self.event = Dict[Int, Int]()

    def count(self) raises -> Int:
        return self.families.count(self.root)

    def may(self) raises -> List[Int]:
        """The atoms in some past and not in all."""
        var seen = Dict[Int, Bool]()
        var out = List[Int]()
        for n in self.families.nodes(self.root):
            var x = self.event[self.families.var_[n] & 0xFFFFFFFF]
            if x not in seen:
                seen[x] = True
                out.append(x)
        return out^


@fieldwise_init
struct _Arrival(Copyable, Movable):
    """A last step of the paths of one state: from the state before, over the
    edge `tail` `head` of G_k, `depth` steps from the root."""

    var level: Int
    var state: String
    var tail: Int
    var head: Int
    var depth: Int


struct Circuit(Movable):
    """The clauses behind one walk, as a Horn program."""

    var program: Program
    var goals: List[Int]
    """The walk's moves."""
    var event: Dict[Int, Int]
    """The event each counted atom of the program stands for."""
    var number: Dict[Int, Int]
    """The atom of each event."""
    var states: Dict[String, Int]
    var nodes: Dict[Tuple3, Int]
    var before: Dict[String, List[_Arrival]]

    def __init__(out self):
        self.program = Program()
        self.goals = List[Int]()
        self.event = Dict[Int, Int]()
        self.number = Dict[Int, Int]()
        self.states = Dict[String, Int]()
        self.nodes = Dict[Tuple3, Int]()
        self.before = Dict[String, List[_Arrival]]()

    def arrive(
        mut self, key: String, level: Int, state: String, tail: Int, head: Int, depth: Int,
    ) raises:
        if key not in self.before:
            self.before[key] = List[_Arrival]()
        for way in self.before[key]:
            if way.state == state:
                return
        self.before[key].append(_Arrival(level, state, tail, head, depth))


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
        first: Bool,
    ) raises:
        """Extends the path of G_k (level k - 1) at v to `target`, `left` steps
        more, adding to `body` what each step asks of level k and the one before.
        Only atoms in `within` are used, if it is not empty. Stops at one path if
        `first`."""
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
            if not open:
                continue
            for y in ask:
                if y not in body:
                    body.append(y)
            path.append(w)
            self._paths(k, w, target, left - 1, path, body, out, within, first)
            _ = path.pop()
            body.shrink(mark)
            if first and out:
                return

    def _ways(
        mut self, x: Int, within: Dict[Int, Bool], first: Bool,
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
        self._paths(k, start, u, d, path, ask, out, within, first)
        return out^

    def supported(mut self, x: Int, within: Dict[Int, Bool]) raises -> Bool:
        """Whether some clause of x has its body inside `within`."""
        return Bool(self._ways(x, within, True))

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
            var way = self._ways(x, Dict[Int, Bool](), True)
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

    def compile(mut self) raises -> Circuit:
        """The clauses reachable back from the moves. A path is not listed whole:
        an uncounted atom stands for "a path from the root to v over exactly the
        vertices S", whatever its order, so paths share all they can (the states
        of Held and Karp)."""
        var out = Circuit()
        for m in self.moves:
            out.goals.append(self._emit(m, out))
        return out^

    def must(mut self) raises -> List[Int]:
        """The events in every causal past, from the past cones."""
        var c = self.compile()
        var out = List[Int]()
        for a in c.program.must(c.goals):
            out.append(c.event[a])
        return self._in_time(out)

    def pasts(mut self, limit: Int = 4_000_000) raises -> Pasts:
        """Every causal past at once: the circuit, compiled into a family of
        sets. What all pasts hold comes from the cones first; only what they
        choose between is stored. Raises past `limit` diagram nodes."""
        var c = self.compile()
        var out = Pasts(Families(limit))
        var must = c.program.must(c.goals)
        out.root = c.program.family(c.goals, must, out.families)
        for a in must:
            out.must.append(c.event[a])
        for n in out.families.nodes(out.root):
            var a = out.families.var_[n] & 0xFFFFFFFF
            out.event[a] = c.event[a]
        return out^

    def all(mut self, mut complete: Bool, limit: Int = 100_000) raises -> List[List[Int]]:
        """Every causal past, listed: at most `limit` of them, else `complete`
        is left False."""
        var family = self.pasts()
        complete = family.count() <= limit
        var out = List[List[Int]]()
        for extra in family.families.sets(family.root, limit):
            var past = family.must.copy()
            for v in extra:
                past.append(family.event[v & 0xFFFFFFFF])
            out.append(self._in_time(past))
        return out^

    # ---- the circuit, with paths shared ---------------------------------------

    def _emit(mut self, x: Int, mut c: Circuit) raises -> Int:
        """The circuit's atom for event x."""
        if x in c.number:
            return c.number[x]
        var k = self.level[x]
        var clauses = List[List[Int]]()
        if k == 0:
            clauses.append(List[Int]())
        elif self.jump(x):
            var before = self._emit(self.atom(k - 1, -1, 0), c)
            var root = self.walker.levels[k - 1].root
            if self.walker.levels[k - 1].time[root] == self._top(k - 1):
                clauses.append([before])
            else:
                var near = self.walker.neighbours(k - 1, root)
                for p in near:
                    if self.walker.levels[k - 1].time[p] + 1 != self.walker.levels[k - 1].time[root]:
                        continue
                    var y = self._emit(self.atom(k - 1, p, root), c)
                    clauses.append([before, y])
        else:
            var ask: List[Int] = [self._emit(self.atom(k, -1, 0), c)]
            var walked = self._walked(x)
            if walked >= 0:
                ask.append(self._emit(walked, c))
            ask.append(self._reached(k, self.tail[x], c))
            clauses.append(ask^)
        var number = c.program.add(clauses^, True, (0xFFFFFF - self.time(x)) << 6)
        c.number[x] = number
        c.event[number] = x
        return number

    def _reached(mut self, k: Int, a: Int, mut c: Circuit) raises -> Int:
        """The uncounted atom for "a path of G_k has led to node a of G_(k+1)",
        made once for all the edges that leave a."""
        var node = Tuple3(k, a, 0)
        if node in c.nodes:
            return c.nodes[node]
        var u = self.walker.levels[k].below[a]
        var d = self.walker.levels[k].time[a] - self._top(k)
        var path: List[Int] = [self.walker.levels[k - 1].root]
        var seen = Dict[String, Bool]()
        var ends = List[String]()
        _ = self._states(k, u, d, path, seen, ends, c)
        var clauses = List[List[Int]]()
        for key in ends:
            clauses.append([self._state(key, c)])
        var number = c.program.add(clauses^, False)
        c.nodes[node] = number
        return number

    def _states(
        mut self, k: Int, target: Int, left: Int, mut path: List[Int],
        mut seen: Dict[String, Bool], mut ends: List[String], mut c: Circuit,
    ) raises -> String:
        """Follows the paths of G_k on from `path` to `target`, `left` steps
        more, noting for each state on the way what can come before it. Returns
        the state's key, or "" if `target` cannot be reached from it. `ends`
        gets the states at the target."""
        var v = path[len(path) - 1]
        var sorted_ = path.copy()
        sort(sorted_)
        var key = String(k, " ", v, ":")
        for w in sorted_:
            key += String(w, ",")
        if key in seen:
            return key if seen[key] else String()
        var live = left == 0 and v == target
        if live:
            ends.append(key)
        if left > 0 and v != target and self.walker._apart(k - 1, v, target) <= left:
            var near = self.walker.neighbours(k - 1, v)
            for w in near:
                if w in path:
                    continue
                path.append(w)
                var next = self._states(k, target, left - 1, path, seen, ends, c)
                _ = path.pop()
                if next:
                    live = True
                    c.arrive(next, k, key, v, w, len(path) - 1)
        seen[key] = live
        return key if live else String()

    def _state(mut self, key: String, mut c: Circuit) raises -> Int:
        """The circuit's atom for a path state."""
        if key in c.states:
            return c.states[key]
        var clauses = List[List[Int]]()
        var rank = 0
        if key not in c.before:
            clauses.append(List[Int]())  # the root, before any step
        else:
            var ways = c.before[key].copy()
            for way in ways:
                var k = way.level
                var body: List[Int] = [
                    self._state(way.state, c),
                    self._emit(self._edge(k - 1, way.tail, way.head), c),
                ]
                if self.lifts:
                    var at = self._top(k) + way.depth
                    var a = self.walker._node(k, way.tail, at)
                    var b = self.walker._node(k, way.head, at + 1)
                    body.append(self._emit(self.atom(k, a, b), c))
                clauses.append(body^)
        var number = c.program.add(clauses^, False, rank)
        c.states[key] = number
        return number

    def proof(mut self, past: List[Int]) raises -> List[List[Int]]:
        """For each atom of a causal past, in its order, one clause inside it."""
        var has = Dict[Int, Bool]()
        for x in past:
            has[x] = True
        var out = List[List[Int]]()
        for x in past:
            var way = self._ways(x, has, True)
            if not way:
                raise Error(self.name(x) + " is not supported")
            out.append(way[0].copy())
        return out^
