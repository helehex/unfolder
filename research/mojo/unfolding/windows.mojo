"""The longest walk with no repeated run of m >= 2 vertices, as a flow
(docs/other-rules/memory-ladder.md).

A *state* is a run of m - 1 vertices and a *transition* a run of m, so such a
walk is a trail in the state digraph, the (m-2)-th line digraph of G with a loop
at each vertex. `solve` drops connectedness from "trail" and asks only that the
transitions balance, which is a min-cost flow. `longest_walk` then joins the
pieces by exchanging transitions that share a run of m - 2 vertices; one piece
left means a walk that long exists.
"""

from .repeats import Adj


struct States(Movable):
    """The state digraph of G under a run of m vertices."""

    var run: List[List[Int]]
    """The vertices of each state."""
    var tail: List[Int]
    """Transition i goes from state tail[i] to state head[i]."""
    var head: List[Int]

    var pairs: Dict[Int, Bool]
    """Every transition, as tail * states + head."""
    var vertices: Int

    def __init__(out self, g: Adj, m: Int):
        self.vertices = len(g)
        self.run = List[List[Int]]()
        for v in range(len(g)):
            self.run.append([v])
        for _ in range(m - 2):
            var longer = List[List[Int]]()
            for s in self.run:
                var last = s[len(s) - 1]
                longer.append(s + [last])
                for w in g[last]:
                    longer.append(s + [w])
            self.run = longer^
        var index = Dict[Int, Int]()
        for i in range(len(self.run)):
            var code = 0
            for v in self.run[i]:
                code = code * len(g) + v
            index[code] = i
        self.tail = List[Int]()
        self.head = List[Int]()
        for i in range(len(self.run)):
            var last = self.run[i][len(self.run[i]) - 1]
            var near = g[last].copy()
            near.append(last)
            for w in near:
                var code = 0
                for j in range(1, len(self.run[i])):
                    code = code * len(g) + self.run[i][j]
                self.tail.append(i)
                self.head.append(index.get(code * len(g) + w, -1))
        self.pairs = Dict[Int, Bool]()
        for i in range(len(self.tail)):
            self.pairs[self.tail[i] * len(self.run) + self.head[i]] = True


struct Flow(Movable):
    """Min-cost max-flow by shortest augmenting paths. Arc 2k has its reverse
    at 2k + 1."""

    var out: List[List[Int]]
    var to: List[Int]
    var room: List[Int]
    var cost: List[Int]

    def __init__(out self, n: Int):
        self.out = List[List[Int]]()
        for _ in range(n):
            self.out.append(List[Int]())
        self.to = List[Int]()
        self.room = List[Int]()
        self.cost = List[Int]()

    def add(mut self, a: Int, b: Int, room: Int, cost: Int):
        self.out[a].append(len(self.to))
        self.to.append(b)
        self.room.append(room)
        self.cost.append(cost)
        self.out[b].append(len(self.to))
        self.to.append(a)
        self.room.append(0)
        self.cost.append(-cost)

    def run(mut self, source: Int, sink: Int) -> Tuple[Int, Int]:
        """(Amount sent, its least cost)."""
        var n = len(self.out)
        var sent = 0
        var paid = 0
        while True:
            var dist = List[Int](length=n, fill=Int.max)
            var by = List[Int](length=n, fill=-1)
            var queued = List[Bool](length=n, fill=False)
            dist[source] = 0
            var queue: List[Int] = [source]
            var at = 0
            while at < len(queue):
                var a = queue[at]
                at += 1
                queued[a] = False
                for e in self.out[a]:
                    var b = self.to[e]
                    if self.room[e] > 0 and dist[a] + self.cost[e] < dist[b]:
                        dist[b] = dist[a] + self.cost[e]
                        by[b] = e
                        if not queued[b]:
                            queued[b] = True
                            queue.append(b)
            if by[sink] < 0:
                return (sent, paid)
            # every bottleneck here is a unit arc or an excess
            var push = Int.max
            var b = sink
            while b != source:
                push = min(push, self.room[by[b]])
                b = self.to[by[b] ^ 1]
            b = sink
            while b != source:
                self.room[by[b]] -= push
                self.room[by[b] ^ 1] += push
                b = self.to[by[b] ^ 1]
            sent += push
            paid += push * dist[sink]


struct Solved(Movable):
    var found: Bool
    var kept: List[Bool]
    """By transition."""
    var start: Int
    var end: Int

    def __init__(out self, found: Bool, var kept: List[Bool], start: Int, end: Int):
        self.found = found
        self.kept = kept^
        self.start = start
        self.end = end


def solve(states: States, r: Int, u: Int, aside: List[Bool] = List[Bool]()) -> Solved:
    """A largest balanced set of transitions from a state starting at r to a
    state ending at u, not using those marked in `aside` (none when empty)."""
    var n = len(states.run)
    var total = len(states.tail)
    # The transitions left out are a flow, at cost 1 each, that makes up the
    # imbalance of the state digraph, less one unit from a start to an end.
    var excess = List[Int](length=n, fill=0)
    var f = Flow(n + 4)
    var source = n
    var sink = n + 1
    var starts = n + 2
    var ends = n + 3
    for i in range(total):
        var free = not aside or not aside[i]
        excess[states.tail[i]] += Int(free)
        excess[states.head[i]] -= Int(free)
        f.add(states.tail[i], states.head[i], Int(free), 1)
    var need = 1
    for s in range(n):
        if excess[s] > 0:
            f.add(source, s, excess[s], 0)
            need += excess[s]
        elif excess[s] < 0:
            f.add(s, sink, -excess[s], 0)
        if states.run[s][0] == r:
            f.add(s, starts, 1, 0)
        if states.run[s][len(states.run[s]) - 1] == u:
            f.add(ends, s, 1, 0)
    f.add(starts, sink, 1, 0)
    f.add(source, ends, 1, 0)
    var got = f.run(source, sink)
    var kept = List[Bool]()
    for i in range(total):
        # arc 2i carries transition i when it is left out
        kept.append(f.room[2 * i] == 1 and (not aside or not aside[i]))
    var start = -1
    var end = -1
    for s in range(n):
        for e in f.out[s]:
            if f.to[e] == starts and e % 2 == 0 and f.room[e] == 0:
                start = s
            if f.to[e] == ends and e % 2 == 1 and f.room[e] == 1:
                end = s
    return Solved(got[0] == need, kept^, start, end)


def longest_walk(states: States, m: Int, r: Int, u: Int) raises -> Tuple[Int, Int]:
    """(Flow bound, pieces left after joining by exchanges). One piece means a
    walk of that many steps exists, checked transition by transition; (-1, 0)
    when nothing balances. Walks of under m - 1 steps hold no run of m and are
    not counted."""
    var solved = solve(states, r, u)
    if not solved.found:
        return (-1, 0)
    var key = Dict[Int, Int]()  # the runs of m - 2 vertices that states share
    var front = List[Int]()  # of each state, its first m - 2 vertices
    var back = List[Int]()  # and its last m - 2
    var base = states.vertices
    for s in states.run:
        for side in range(2):
            var code = 0
            for j in range(side, side + m - 2):
                code = code * base + s[j]
            if code not in key:
                key[code] = len(key)
            (front if side == 0 else back).append(key[code])
    var tail = List[Int]()
    var head = List[Int]()
    for i in range(len(states.tail)):
        if solved.kept[i]:
            tail.append(states.tail[i])
            head.append(states.head[i])
    var real = len(tail)
    tail.append(solved.end)  # the return from the end to the start
    head.append(solved.start)
    while True:
        var root = List[Int]()
        for s in range(len(states.run)):
            root.append(s)
        for i in range(len(tail)):
            var a = find(root, tail[i])
            var b = find(root, head[i])
            root[a] = b
        # For each shared run, an arc into it (by head) or out of it (by tail).
        var into = List[Int](length=len(key), fill=-1)
        var out = List[Int](length=len(key), fill=-1)
        for i in range(real):
            into[front[head[i]]] = i
            out[back[tail[i]]] = i
        var joined = False
        for i in range(len(tail)):
            # exchange heads with a real arc, or (for the return) tails
            var j = into[front[head[i]]]
            if j >= 0 and find(root, tail[j]) != find(root, tail[i]):
                head.swap_elements(i, j)
                joined = True
                break
            j = out[back[tail[i]]]
            if j >= 0 and find(root, tail[j]) != find(root, tail[i]):
                tail.swap_elements(i, j)
                joined = True
                break
        if joined:
            continue
        var parts = Dict[Int, Bool]()
        for i in range(len(tail)):
            parts[find(root, tail[i])] = True
        check(states, tail, head, real, r, u)
        return (real + m - 2, len(parts))


def find(mut root: List[Int], a: Int) -> Int:
    var x = a
    while root[x] != x:
        root[x] = root[root[x]]
        x = root[x]
    return x


def check(states: States, tail: List[Int], head: List[Int], real: Int, r: Int, u: Int) raises:
    """The arcs are distinct transitions that balance, from a start at r to an end at u."""
    var seen = Dict[Int, Bool]()
    var balance = List[Int](length=len(states.run), fill=0)
    var n = len(states.run)
    for i in range(len(tail)):
        balance[tail[i]] += 1
        balance[head[i]] -= 1
        if i == real:
            continue
        var pair = tail[i] * n + head[i]
        if pair in seen or pair not in states.pairs:
            raise Error("not a set of transitions")
        seen[pair] = True
    for b in balance:
        if b != 0:
            raise Error("unbalanced")
    if states.run[head[real]][0] != r or states.run[tail[real]][len(states.run[0]) - 1] != u:
        raise Error("wrong ends")


def pieces(states: States) -> List[Bool]:
    """The transitions on one edge only, at m = 3: the stays vvv, and the there
    and back aba, bab."""
    var out = List[Bool]()
    for i in range(len(states.tail)):
        ref a = states.run[states.tail[i]]
        ref b = states.run[states.head[i]]
        out.append(a[0] == b[1])
    return out^


def steps_with_pieces(states: States, r: Int, u: Int) -> Int:
    """The longest balanced set that holds every piece, in steps. When this is
    the longest walk, every length from dist(r, u) up to it occurs (section 8)."""
    var aside = pieces(states)
    var solved = solve(states, r, u, aside)
    if not solved.found:
        return -1
    var total = 1
    for i in range(len(states.tail)):
        total += Int(solved.kept[i] or aside[i])
    return total


def interval_certified(states: States, vertices: Int, r: Int, u: Int, longest: Int) -> Bool:
    """Whether the two proved ranges of D(u) meet, at m = 3: from dist(r, u) to
    `steps_with_pieces`, and the last `vertices` lengths below the longest, by
    dropping its stays one at a time."""
    var held = steps_with_pieces(states, r, u)
    return held >= 0 and longest - vertices <= held + 1
