"""The past of a walk read off its labels, with no graph built (docs/rule/causal.md,
"Interval").

The past is the walk's own steps and jumps, and for each step the edge it walked
one graph down, the edge that one walked, and so on to a stay: its birth lines.
An edge walks the edge between its ends' labels with the last entry dropped. Every
enabling holds these, the walk's birth lines. To G5 they are its one smallest
enabling; from G6 some walks need more (check_birth_lines.mojo).
"""

from unfolding.lazy import Walker
from unfolding.total import list_text, time


struct Events(Movable):
    """The events met so far, numbered. An edge belongs to the graphs of one
    history, known by the roots jumped to."""

    var ids: Dict[String, Int]
    var jump: List[Bool]
    var tail: List[List[Int]]
    var head: List[List[Int]]
    """The labels each event leads from and to: its edge's ends, earlier first,
    or the node jumped from and the root jumped to. The head's last entry is the
    event's time."""

    def __init__(out self):
        """The jump from nothing onto G1 is event 0."""
        self.ids = Dict[String, Int]()
        self.jump = [True]
        self.tail = [List[Int]()]
        self.head = [List[Int]()]

    def time(self, e: Int) -> Int:
        return time(self.head[e]) if self.head[e] else 0

    def top(self, past: List[Int]) -> Int:
        """The event a past is the past of: its latest, the others being causes."""
        var best = 0  # the start, which every past holds
        for e in past:
            if self.time(e) > self.time(best):
                best = e
        return best

    def _add(
        mut self, key: String, jump: Bool, tail: List[Int], head: List[Int],
        mut past: List[Int],
    ) raises:
        if key not in self.ids:
            self.ids[key] = len(self.jump)
            self.jump.append(jump)
            self.tail.append(tail.copy())
            self.head.append(head.copy())
        var e = self.ids[key]
        if e not in past:
            past.append(e)

    def move(
        mut self, roots: List[List[Int]], var tail: List[Int],
        var head: List[Int], mut past: List[Int],
    ) raises:
        """Adds what the move from `tail` to `head` needs. `roots` are the
        labels jumped to so far, this move's included."""
        var history = List[String]()
        var so_far = String("")
        history.append(so_far)
        for r in roots:
            so_far += list_text(r)
            history.append(so_far)
        if len(head) > len(tail):
            self._add(history[len(head)], True, tail, head, past)
            return
        while len(head) and tail != head:
            if time(tail) > time(head):
                swap(tail, head)
            self._add(history[len(head)] + ":" + list_text(tail) + list_text(head), False, tail, head, past)
            _ = tail.pop()
            _ = head.pop()


struct Walk(Copyable, Movable):
    """A walk so far and its past."""

    var walker: Walker
    var roots: List[List[Int]]
    var past: List[Int]

    def __init__(out self):
        self.walker = Walker()
        self.roots = List[List[Int]]()
        self.past = [0]

    def take(mut self, mut events: Events, open: List[Int], i: Int) raises:
        """Move i of `walker.moves()`, which gave `open`."""
        var tail = self.walker.label()
        self.walker.take(open, i)
        var head = self.walker.label()
        if len(head) > len(tail):
            self.roots.append(head.copy())
        events.move(self.roots, tail^, head^, self.past)


def every_past(mut events: Events, depth: Int, levels: Int = 0) raises -> List[List[Int]]:
    """The distinct pasts of the walks of at most `depth` moves, and if `levels`
    is given, on no graph past G_levels. Two pasts are taken to be one when two
    sums over their events agree."""
    var out = List[List[Int]]()
    var seen = Dict[Int, Bool]()

    def keep(past: List[Int]) raises {mut out, mut seen}:
        var sum: UInt64 = 0
        var mix: UInt64 = 0
        for e in past:
            var h = (UInt64(e) + 1) * 0x9E3779B97F4A7C15
            h = (h ^ (h >> 29)) * 0xBF58476D1CE4E5B9
            h = h ^ (h >> 32)
            sum += h
            mix ^= h * 0x94D049BB133111EB
        var key = Int(sum ^ (mix << 1))
        if key not in seen:
            seen[key] = True
            out.append(past.copy())

    var walks: List[Walk] = [Walk()]
    var moves: List[Int] = [0]
    keep(walks[0].past)
    while walks:
        var walk = walks.pop()
        var made = moves.pop()
        if made == depth:
            continue
        var open = walk.walker.moves()
        # the last choice is the jump, unless it would leave G_levels
        var jump = levels == 0 or len(walk.walker.label()) < levels - 1
        for i in range(len(open) + Int(jump)):
            var next = walk.copy()
            next.take(events, open, i)
            keep(next.past)
            walks.append(next^)
            moves.append(made + 1)
    return out^
