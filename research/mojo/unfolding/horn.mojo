"""A Horn program without cycles, and what every causal past, and all of them,
hold (docs/rule/proofs.md).

Atoms are numbered causes first: a clause of atom a names only atoms below a.
An atom is counted if it belongs to a past (an event); the others (a node having
been reached) are free.
"""

from unfolding.zdd import Families, EMPTY, NONE


struct Program(Movable):
    var clauses: List[List[List[Int]]]
    """`clauses[a]`: bodies, any one of which allows a."""
    var counted: List[Bool]
    var rank: List[Int]
    """Where each atom goes in a diagram of pasts: smaller nearer the top."""

    def __init__(out self):
        self.clauses = List[List[List[Int]]]()
        self.counted = List[Bool]()
        self.rank = List[Int]()

    def add(
        mut self, var clauses: List[List[Int]], counted: Bool = True, rank: Int = -1,
    ) -> Int:
        """A new atom. Its clauses name atoms already added. Without a rank,
        effects go nearer the top."""
        self.rank.append(rank if rank >= 0 else (1 << 30) - len(self.clauses))
        self.clauses.append(clauses^)
        self.counted.append(counted)
        return len(self.clauses) - 1

    def must(self, goals: List[Int]) -> List[Int]:
        """The counted atoms in every past of the goals, from one pass over the
        past cones: a's are a itself and what every clause of a needs through
        its body (`needs_iff` in Horn.lean). One bit per counted atom, so memory
        grows as atoms times counted atoms."""
        var events = List[Int]()  # the counted atoms
        var bit = List[Int](length=len(self.clauses), fill=-1)
        for a in range(len(self.clauses)):
            if self.counted[a]:
                bit[a] = len(events)
                events.append(a)
        var words = (len(events) + 63) >> 6
        var cone = List[List[UInt64]](capacity=len(self.clauses))
        for a in range(len(self.clauses)):
            var every = List[UInt64](length=words, fill=0)
            for i in range(len(self.clauses[a])):
                var through = List[UInt64](length=words, fill=0)
                for b in self.clauses[a][i]:
                    for w in range(words):
                        through[w] |= cone[b][w]
                if i == 0:
                    every = through^
                else:
                    for w in range(words):
                        every[w] &= through[w]
            if bit[a] >= 0:
                every[bit[a] >> 6] |= UInt64(1) << UInt64(bit[a] & 63)
            cone.append(every^)
        var out = List[Int]()
        for i in range(len(events)):
            for g in goals:
                if (cone[g][i >> 6] >> UInt64(i & 63)) & 1:
                    out.append(events[i])
                    break
        return out^

    def family(
        self, goals: List[Int], must: List[Int], mut families: Families,
    ) raises -> Int:
        """What the pasts of the goals hold beyond `must`, which all of them do:
        the provenance circuit, compiled. A variable's atom is its low 32 bits."""
        var sure = List[Bool](length=len(self.clauses), fill=False)
        for a in must:
            sure[a] = True
        # what is free given the sure atoms: an uncounted atom with such a clause
        for a in range(len(self.clauses)):
            if not self.counted[a]:
                for body in self.clauses[a]:
                    var free = True
                    for b in body:
                        free = free and sure[b]
                    sure[a] = sure[a] or free
        var made = Dict[Int, Int]()
        var root = EMPTY
        # every goal and every atom in all pasts needs a clause
        for a in must:
            root = families.both(root, self._any(a, sure, made, families))
        for g in goals:
            if not sure[g]:
                root = families.both(root, self._given(g, sure, made, families))
        return root

    def _any(
        self, a: Int, sure: List[Bool], mut made: Dict[Int, Int], mut families: Families,
    ) raises -> Int:
        """The smallest sets that give a one of its clauses."""
        for body in self.clauses[a]:
            var free = True
            for b in body:
                free = free and sure[b]
            if free:
                return EMPTY  # it absorbs the others
        var any = NONE
        for body in self.clauses[a]:
            var all_ = EMPTY
            for b in body:
                if not sure[b]:
                    all_ = families.both(all_, self._given(b, sure, made, families))
            any = families.either(any, all_)
        return any

    def _given(
        self, a: Int, sure: List[Bool], mut made: Dict[Int, Int], mut families: Families,
    ) raises -> Int:
        """The smallest sets that give a itself."""
        if a not in made:
            var needs = self._any(a, sure, made, families)
            if self.counted[a]:
                needs = families.both(families.single((self.rank[a] << 32) + a), needs)
            made[a] = needs
        return made[a]
