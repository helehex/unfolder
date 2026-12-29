"""The events of the unfolder in causal order, and the interval between two of
them (docs/rule/causal.md, "Spacetime").

An event is a move together with its past (pasts.mojo), and comes before another
when its past is inside the other's. Two events are

- **branchlike** if their pasts jump from different roots at some level, so that
  no history has both;
- else **timelike** if one comes before the other, with the interval
  tau = the links in the longest causal chain between them (`Order.chain`);
- else **spacelike**, with the interval sigma = a + b, where a = `Order.apart(p, q)`
  is the longest chain in p's past outside q's, and b the same from q.
"""

from unfolding.pasts import Events, every_past
from unfolding.total import list_text


comptime TIMELIKE = 0
comptime SPACELIKE = 1
comptime BRANCHLIKE = 2


@fieldwise_init
struct Order(Movable):
    """The events to some depth, each known by its past, in causal order."""

    var head: List[List[Int]]
    """The label each event leads to."""
    var jump: List[Bool]
    var t: List[Int]
    var below: List[List[Int]]
    """The events before each one, earliest first."""
    var under: List[List[Bool]]
    """`under[j][i]`: i is before j, or is j."""
    var links: List[List[Int]]
    """Those of `below` with nothing between: its direct causes."""
    var roots: List[Dict[Int, String]]
    """The root each past jumps from, by level: its history."""
    var past: List[List[Int]]
    """Each event's past, as event numbers of `events`."""
    var events: Events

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

    def apart(self, p: Int, q: Int) -> Int:
        """a(p, q): the events in the longest chain of p's past, p included, that
        are not in q's. It is 0 exactly when p is q or before it."""
        var high = List[Int](length=len(self.t), fill=0)
        var best = 0

        def reach(i: Int) {mut high, mut best, imm self, imm q}:
            if self.under[q][i]:
                return
            for j in self.links[i]:
                high[i] = max(high[i], high[j])
            high[i] += 1
            best = max(best, high[i])

        for i in self.below[p]:
            reach(i)
        reach(p)
        return best

    def one_history(self, p: Int, q: Int) raises -> Bool:
        """Whether some history has both."""
        for item in self.roots[p].items():
            if item.key in self.roots[q] and self.roots[q][item.key] != item.value:
                return False
        return True

    def kind(self, p: Int, q: Int) raises -> Int:
        if not self.one_history(p, q):
            return BRANCHLIKE
        return TIMELIKE if self.under[p][q] or self.under[q][p] else SPACELIKE


def causal_order(depth: Int) raises -> Order:
    """Every event of the walks of at most `depth` moves."""
    var events = Events()
    var found = every_past(events, depth)
    var n = len(found)
    var times = List[Int]()
    for past in found:
        times.append(events.time(events.top(past)))
    # number the events by time, so causes come first
    var pasts = List[List[Int]]()
    var t = List[Int]()
    for time in range(depth + 1):
        for i in range(n):
            if times[i] == time:
                pasts.append(found[i].copy())
                t.append(time)

    var head = List[List[Int]]()
    var jump = List[Bool]()
    var has = List[List[Bool]]()
    var roots = List[Dict[Int, String]]()
    for past in pasts:
        var e = events.top(past)
        head.append(events.head[e].copy())
        jump.append(events.jump[e])
        var row = List[Bool](length=len(events.jump), fill=False)
        var chosen = Dict[Int, String]()
        for f in past:
            row[f] = True
            if events.jump[f]:
                chosen[len(events.tail[f])] = list_text(events.tail[f])
        has.append(row^)
        roots.append(chosen^)

    var below = List[List[Int]](length=n, fill=List[Int]())
    var under = List[List[Bool]](length=n, fill=List[Bool](length=n, fill=False))
    for i in range(n):
        under[i][i] = True
        for j in range(i):
            if t[j] == t[i]:
                break
            var inside = True
            for f in pasts[j]:
                inside = inside and has[i][f]
            if inside:
                below[i].append(j)
                under[i][j] = True
    var links = List[List[Int]](length=n, fill=List[Int]())
    for i in range(n):
        var through = List[Bool](length=n, fill=False)
        for j in below[i]:
            for k in below[j]:
                through[k] = True
        for j in below[i]:
            if not through[j]:
                links[i].append(j)
    return Order(head^, jump^, t^, below^, under^, links^, roots^, pasts^, events^)
