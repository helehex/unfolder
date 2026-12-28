"""A spacetime diagram of the unfolder: the causal order of its events around
one of them (docs/causal.md, "Spacetime").

    mojo run -I mojo mojo/draw_spacetime.mojo          # every event to t = 6
    mojo run -I mojo mojo/draw_spacetime.mojo 7 2      # to t = 7, seed 2

An event is a move together with its past, the events it cannot be made without.
One event comes before another when it is in the other's past. Down is t, the
longest causal chain from the start; across means nothing, and is chosen to keep
the links short. About one event p, chosen among those with the most on both
sides, the others are in its past, in its future, or neither: spacelike. The
interval between p and a related event is the longest causal chain between them.
"""

from std.random import random_ui64, seed
from std.sys import argv

from figures.scene import Scene, INK, ORANGE, GREEN, RED
from figures.render import save
from figures.total_layout import born_back
from unfolding.pasts import Events, every_past
from unfolding.total import list_text


@fieldwise_init
struct Order(Movable):
    """The events to some depth, each known by its past, in causal order."""

    var head: List[List[Int]]
    """The label each event leads to."""
    var jump: List[Bool]
    var t: List[Int]
    var below: List[List[Int]]
    """The events before each one."""
    var links: List[List[Int]]
    """Those of `below` with nothing between: its direct causes."""

    def chain(self, p: Int) -> List[Int]:
        """For each event after p, the links in the longest chain from p to it;
        -1 for the rest."""
        var far = List[Int](length=len(self.t), fill=-1)
        far[p] = 0
        var last = 0
        for t in self.t:
            last = max(last, t)
        for t in range(self.t[p] + 1, last + 1):
            for i in range(len(self.t)):
                if self.t[i] != t:
                    continue
                for j in self.links[i]:
                    if far[j] >= 0:
                        far[i] = max(far[i], far[j] + 1)
        return far^


def causal_order(depth: Int) raises -> Order:
    var events = Events()
    var pasts = every_past(events, depth)
    var n = len(pasts)
    var head = List[List[Int]]()
    var jump = List[Bool]()
    var t = List[Int]()
    var has = List[List[Bool]]()
    for i in range(n):
        var e = events.top(pasts[i])
        head.append(events.head[e].copy())
        jump.append(events.jump[e])
        t.append(events.time(e))
        var row = List[Bool](length=len(events.jump), fill=False)
        for f in pasts[i]:
            row[f] = True
        has.append(row^)
    var below = List[List[Int]](length=n, fill=List[Int]())
    for i in range(n):
        for j in range(n):
            if t[j] >= t[i]:
                continue
            var inside = True
            for f in pasts[j]:
                inside = inside and has[i][f]
            if inside:
                below[i].append(j)
    var links = List[List[Int]](length=n, fill=List[Int]())
    for i in range(n):
        var through = List[Bool](length=n, fill=False)
        for j in below[i]:
            for k in below[j]:
                through[k] = True
        for j in below[i]:
            if not through[j]:
                links[i].append(j)
    return Order(head^, jump^, t^, below^, links^)


def columns(order: Order, sweeps: Int) -> List[Float64]:
    """Where each event goes across, in units of one place: each row is sorted by
    the mean of its neighbours, over and over, and centred."""
    var n = len(order.t)
    var last = 0
    for t in order.t:
        last = max(last, t)
    var rows = List[List[Int]](length=last + 1, fill=List[Int]())
    for i in range(n):
        rows[order.t[i]].append(i)
    var near = order.links.copy()
    for i in range(n):
        for j in order.links[i]:
            near[j].append(i)
    var x = List[Float64](length=n, fill=0.0)

    def spread(row: List[Int]) {mut x}:
        for at in range(len(row)):
            x[row[at]] = Float64(at) - Float64(len(row) - 1) / 2

    for row in rows:
        spread(row)
    for _ in range(sweeps):
        for r in range(len(rows)):
            var want = List[Float64](length=n, fill=0.0)
            for i in rows[r]:
                var sum = x[i]
                for j in near[i]:
                    sum += x[j]
                want[i] = sum / Float64(len(near[i]) + 1)
            # insertion sort, which keeps ties as they are
            for a in range(1, len(rows[r])):
                var b = a
                while b and want[rows[r][b - 1]] > want[rows[r][b]]:
                    rows[r].swap_elements(b - 1, b)
                    b -= 1
            spread(rows[r])
    return x^


def main() raises:
    var args = argv()
    var depth = atol(args[1]) if len(args) > 1 else 6
    var which = atol(args[2]) if len(args) > 2 else 1
    var order = causal_order(depth)
    var n = len(order.t)

    var after = List[Int](length=n, fill=0)
    for i in range(n):
        for j in order.below[i]:
            after[j] += 1
    var best = List[Int]()
    var most = -1
    for i in range(n):
        var both = min(len(order.below[i]), after[i])
        if both > most:
            most = both
            best.clear()
        if both == most:
            best.append(i)
    seed(which)
    var p = best[Int(random_ui64(0, UInt64(len(best) - 1)))]
    var far = order.chain(p)
    var past = List[Bool](length=n, fill=False)
    past[p] = True
    for j in order.below[p]:
        past[j] = True

    # 0 spacelike, 1 past, 2 future, 3 p
    var kind = List[Int](length=n, fill=0)
    var count: List[Int] = [0, 0, 0, 0]
    for i in range(n):
        kind[i] = 3 if i == p else 1 if past[i] else 2 if far[i] > 0 else 0
        count[kind[i]] += 1

    var x = columns(order, 60)
    var wide = 0.0
    var last = 0
    for i in range(n):
        wide = max(wide, abs(x[i]))
        last = max(last, order.t[i])
    var unit = 13.0
    var tall = 110.0
    var middle = 70.0 + unit * wide
    var top = 110.0
    var s = Scene()
    var width = max(middle + unit * wide + 40, 820.0)
    var name = list_text(order.head[p]).replace(" ", "")
    s.text(20, 28, String("Spacetime of the unfolder: every event to t = ", depth, ", around the event p into ", name), 17, INK, "start", True)
    s.text(20, 50, "Down: t, the longest causal chain from the start. Across has no meaning.", 12, INK, "start")
    s.text(20, 68, String("Red: the past of p (", count[1], "). Green: its future (", count[2], "), numbered by the interval from p. Grey: spacelike (", count[0], ")."), 12, INK, "start")
    for t in range(last + 1):
        var y = top + tall * Float64(t)
        s.line(52, y, width - 20, y, INK, 0.4, "1 5", 0.3)
        s.text(20, y + 4, String("t = ", t), 11, INK, "start")
    var colours: List[String] = [INK, RED, GREEN, ORANGE]
    # the links of the two cones over the rest
    for pass_ in range(2):
        for i in range(n):
            for j in order.links[i]:
                var mine = past[i] and past[j]
                var theirs = far[i] >= 0 and far[j] >= 0
                if Int(mine or theirs) != pass_:
                    continue
                var a = j
                var b = i
                # arrows are birth arrows; causes are always above
                if born_back(order.head[j], order.head[i]):
                    a, b = b, a
                var walked = not order.jump[i] and len(order.head[j]) < len(order.head[i])
                s.edge(
                    middle + unit * x[a], top + tall * Float64(order.t[a]),
                    middle + unit * x[b], top + tall * Float64(order.t[b]),
                    3.5, RED if mine else GREEN if theirs else INK,
                    1.3 if mine or theirs else 0.6, 4.5 if mine or theirs else 3.5,
                    "4 3" if walked else "", 1.0 if mine or theirs else 0.3,
                )
    for i in range(n):
        var px = middle + unit * x[i]
        var py = top + tall * Float64(order.t[i])
        s.circle(px, py, 6.0 if i == p else 3.5, colours[kind[i]], 2.6 if i == p else 1.4)
        if kind[i] == 2:
            s.text(px + 4.5, py - 4, String(far[i]), 8, GREEN, "start")
        if i == p:
            s.text(px + 9, py - 6, "p", 13, ORANGE, "start", True)
    var foot = top + tall * Float64(last) + 30
    var notes: List[String] = [
        "A circle is an event: a move, with the past that caused it. Solid link: the walk's previous move. Dashed: the edge walked.",
        "Timelike: joined by a chain going down. Spacelike: neither is in the other's past. Arrows are birth arrows.",
        "Pasts are read off labels: checked against the graphs to G5, conjectured beyond.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 19 * Float64(i), notes[i], 12, INK, "start")
    save(s, "figures/causal/spacetime.svg", Int(width), Int(foot + 64))
    var late = 0
    for i in range(n):
        late += Int(far[i] > 0 and far[i] < order.t[i] - order.t[p])
    print(n, "events; p into", name, ": past", count[1], "future", count[2], "spacelike", count[0], "; chain shorter than the difference in t:", late)
