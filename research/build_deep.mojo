"""The causal order of all walks together with no stopping rule, merged by label
(docs/rule/causal.md, "With no stopping rule"). Labels are increasing lists of
times. An event is a step (v, s - 1) to (w, s), w equal or next to v, or the jump
from y to y with t(y) + 1 appended. A step needs one event into its tail and the
step it walks; a jump needs one event into y.

For each node: what some way of causing it uses (may) and what every way uses
(must), with the may order checked against its formula.

Run from research/:

    mojo run -I mojo experiments/free_order.mojo
"""

from std.testing import assert_equal

from unfolding.counts import lattice_steps
from unfolding.lattice import distance

comptime TIMES = 12
comptime WORDS = 1024


def text(w: List[Int]) -> String:
    var out = String("[")
    for x in w:
        out += String(x) + " "
    return out + "]"


def time(w: List[Int]) -> Int:
    return w[len(w) - 1] if w else 0


def cut(w: List[Int], length: Int) -> List[Int]:
    var out = List[Int]()
    for i in range(length):
        out.append(w[i])
    return out^


struct Set(Copyable, Movable):
    var bits: List[UInt64]

    def __init__(out self, full: Bool = False):
        self.bits = List[UInt64](length=WORDS, fill=~UInt64(0) if full else 0)

    def add(mut self, i: Int):
        self.bits[i // 64] |= UInt64(1) << UInt64(i % 64)

    def has(self, i: Int) -> Bool:
        return (self.bits[i // 64] >> UInt64(i % 64)) & 1 == 1

    def join(mut self, other: Set):
        for i in range(WORDS):
            self.bits[i] |= other.bits[i]

    def meet(mut self, other: Set):
        for i in range(WORDS):
            self.bits[i] &= other.bits[i]


def main() raises:
    # the nodes, by time: every increasing list of times
    var nodes: List[List[Int]] = [List[Int]()]
    var place = Dict[String, Int]()
    place[text(nodes[0])] = 0
    for s in range(1, TIMES + 1):
        var before = len(nodes)
        for i in range(before):
            var longer = nodes[i].copy()
            longer.append(s)
            place[text(longer)] = len(nodes)
            nodes.append(longer^)

    # events are numbered by the time of the node they make
    var head = List[Int]()
    var event = Dict[Int, Int]()  # tail node * 65536 + head node
    var may = List[Set]()
    var must = List[Set]()
    var may_node: List[Set] = [Set()]
    var must_node: List[Set] = [Set()]
    for n in range(1, len(nodes)):
        ref x = nodes[n]
        var k = len(x)
        var s = x[k - 1]
        var some = Set()
        var all_ = Set(True)

        def use(tail: Int, walked: Int) {mut head, mut event, mut may, mut must, mut some, mut all_, imm may_node, imm must_node, imm n}:
            var e = len(head)
            head.append(n)
            event[tail * 65536 + n] = e
            var a = may_node[tail].copy()
            var b = must_node[tail].copy()
            if walked >= 0:
                a.join(may[walked])
                b.join(must[walked])
            a.add(e)
            b.add(e)
            some.join(a)
            all_.meet(b)
            may.append(a^)
            must.append(b^)

        # the jump from the node with the last time dropped
        var y = cut(x, k - 1)
        if s == time(y) + 1:
            use(place[text(y)], -1)
        # the steps from a node one tick earlier
        var v_of = cut(x, k - 1)
        for step in lattice_steps(k - 1):
            var v = List[Int]()
            var increasing = True
            for i in range(k - 1):
                v.append(v_of[i] + step[i])
                increasing = increasing and v[i] > (v[i - 1] if i else 0)
            if not increasing or time(v) > s - 1 or (k == 1 and s == 1):
                continue
            var from_ = v.copy()
            from_.append(s - 1)
            if text(from_) not in place:
                continue
            var walked = -1
            if v != v_of:
                var a = place[text(v)]
                var b = place[text(v_of)]
                if time(v) > time(v_of):
                    swap(a, b)
                walked = event[a * 65536 + b]
            use(place[text(from_)], walked)
        may_node.append(some^)
        must_node.append(all_^)
    if len(head) > 64 * WORDS:
        raise Error("too many events for the sets")

    # y may cause x exactly when a walk of t(x) - t(y') moves goes from y' to x,
    # y' being y after the jumps that bring it to x's level, made at once
    var pairs = 0
    var wrong = 0
    for n in range(1, len(nodes)):
        var seen = List[Bool](length=len(nodes), fill=False)
        for e in range(len(head)):
            if may_node[n].has(e):
                seen[head[e]] = True
        for m in range(1, len(nodes)):
            ref x = nodes[n]
            ref y = nodes[m]
            var j = len(y)
            var k = len(x)
            var said = False
            if j <= k:
                var up = y.copy()
                while len(up) < k:
                    up.append(time(up) + 1)
                said = time(up) + distance(up, x) <= time(x)
            pairs += Int(seen[m])
            wrong += Int(said != seen[m])
    print("nodes to time", TIMES, ":", len(nodes), " events:", len(head))
    print("pairs y may cause x:", pairs, " formula wrong on", wrong)

    print("what every way of causing a node uses: node, the nodes those events make")
    var most = 0
    for n in range(1, len(nodes)):
        var forced = String()
        var count = 0
        for e in range(len(head)):
            if must_node[n].has(e):
                count += 1
                forced += text(nodes[head[e]])
        most = max(most, count)
        if n < 32 or (time(nodes[n]) == TIMES and n % 17 == 0):
            print(" ", text(nodes[n]), ":", forced)
    print("most events every way uses:", most)

    # the walk up to the first pause: with x starting 1, ..., m
    var other = 0
    for n in range(1, len(nodes)):
        ref x = nodes[n]
        var m = 0
        while m < len(x) and x[m] == m + 1:
            m += 1
        var said = Dict[String, Bool]()
        var run = List[Int]()
        for j in range(1, m + 1):
            run.append(j)
            said[text(run)] = True
        if m < len(x) and x[m] == m + 2:
            var up = run.copy()
            up.append(m + 1)
            said[text(up)] = True
            up[m] = m + 2
            said[text(up)] = True
        if m == 0:
            for t in range(1, x[0] + 1):
                var one: List[Int] = [t]
                said[text(one)] = True
        var found = 0
        var right = True
        for e in range(len(head)):
            if must_node[n].has(e):
                found += 1
                right = right and text(nodes[head[e]]) in said
        other += Int(not right or found != len(said))
    print("labels where that differs from the walk up to the first pause:", other)
