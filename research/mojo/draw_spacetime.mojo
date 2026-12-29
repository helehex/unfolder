"""A spacetime diagram of the unfolder: the causal order of its events around
one of them (docs/rule/causal.md, "Spacetime").

    mojo run -I mojo mojo/draw_spacetime.mojo          # every event to t = 6
    mojo run -I mojo mojo/draw_spacetime.mojo 7 2      # to t = 7, seed 2

An event is a move together with its past, the events it cannot be made without.
One event comes before another when it is in the other's past. Down is t, the
longest causal chain from the start; across means nothing, and is chosen to keep
the links short. About one event p, chosen among those with the most on both
sides, the others are in its past, in its future, spacelike (some history has
both), or branchlike (none has). The number beside one is its interval from p
(unfolding/spacetime.mojo).

The same p is also drawn over the total unfolding to G5 merged by label, written
to build/figures/spacetime-total.svg: a red edge is a move of p's past, a green
one is the move of some event in its future. Such an edge stands for many events,
so one that is green may not be after p in another walk.
"""

from std.random import random_ui64, seed
from std.sys import argv

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN, RED, PURPLE
from figures.render import save
from figures.total_layout import born_back, by_column
from unfolding.pasts import Events, every_past
from unfolding.spacetime import causal_order, Order, TIMELIKE, SPACELIKE
from unfolding.total import total_unfolding, list_text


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


def over_total(mut events: Events, mine: List[Int], levels: Int) raises:
    """The past and future of the event whose past is `mine`, on the merged total
    unfolding to G_levels."""
    var pasts = every_past(events, 100, levels)
    var merged = total_unfolding(levels)
    var p = events.top(mine)
    var is_mine = List[Bool](length=len(events.jump), fill=False)
    for e in mine:
        is_mine[e] = True

    # 1 neither, 2 future, 3 past, 4 p; and the edges seen as each
    var colour = List[Int](length=len(events.jump), fill=1)
    for past in pasts:
        var common = 0
        for e in past:
            common += Int(is_mine[e])
        if common == len(mine) and len(past) > len(mine):
            colour[events.top(past)] = 2
    for e in mine:
        colour[e] = 3
    colour[p] = 4
    var edge = Dict[String, Int]()  # the strongest colour of each edge
    var seen = Dict[String, Int]()  # one event of it
    var apart = Dict[String, Bool]()
    var later = Dict[String, Bool]()
    for e in range(1, len(events.jump)):
        if len(events.head[e]) >= levels:
            continue
        var key = list_text(events.tail[e]) + list_text(events.head[e])
        if key not in edge or colour[e] > edge[key]:
            edge[key] = colour[e]
        seen[key] = e
        if colour[e] == 1:
            apart[key] = True
        if colour[e] == 2:
            later[key] = True

    var palette: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    var place = by_column(merged, levels)
    var s = Scene()
    var name = list_text(events.head[p]).replace(" ", "")
    place.frame(s, String("The past and future of the event p into ", name, ", over the total unfolding"), palette)
    var colours: List[String] = [INK, INK, GREEN, RED, ORANGE]
    var count: List[Int] = [0, 0, 0, 0, 0]
    for layer in range(1, 5):
        for entry in edge.items():
            if entry.value != layer:
                continue
            count[layer] += 1
            var e = seen[entry.key]
            var u = events.tail[e].copy()
            var v = events.head[e].copy()
            if born_back(u, v):
                swap(u, v)
            var i = merged[len(u)].find(u)
            var j = merged[len(v)].find(v)
            s.edge(
                place.x[len(u)][i], place.y[len(u)][i], place.x[len(v)][j], place.y[len(v)][j],
                3, colours[layer], 0.6 if layer == 1 else 3.0 if layer == 4 else 1.6,
                4.0 if layer == 1 else 5.0, "6 4" if events.jump[e] else "", 0.3 if layer == 1 else 1.0,
            )
    for k in range(levels):
        for a in range(merged[k].size()):
            s.circle(place.x[k][a], place.y[k][a], 3, INK, 1.0)
    var at = merged[len(events.head[p])].find(events.head[p])
    s.text(place.x[len(events.head[p])][at] + 9, place.y[len(events.head[p])][at] + 4, "p", 13, ORANGE, "start", True)
    var mixed = 0
    for key in later.keys():
        mixed += Int(key in apart)
    var notes: List[String] = [
        "Orange: p. Red: the moves p cannot be made without. Green: moves of some event in p's future. Grey: the rest, spacelike or branchlike.",
        "Solid: a step. Dashed: a jump. Every move goes one row down; arrows point at birth.",
        String("An edge stands for every event that makes that move: ", mixed, " of the green ones are not in p's future in other walks."),
    ]
    for i in range(len(notes)):
        s.text(20, place.foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, "build/figures/spacetime-total.svg", Int(place.width), Int(place.foot + 60))
    print("over the total unfolding: past", count[3], "edges, future", count[2], ", spacelike", count[1], "; green and also not after p", mixed)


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

    # 0 branchlike, 1 past, 2 future, 3 p, 4 spacelike
    var kind = List[Int](length=n, fill=0)
    var count: List[Int] = [0, 0, 0, 0, 0]
    var sigma = List[Int](length=n, fill=0)
    for i in range(n):
        if i == p:
            kind[i] = 3
        elif past[i]:
            kind[i] = 1
        elif far[i] > 0:
            kind[i] = 2
        elif order.kind(p, i) == SPACELIKE:
            kind[i] = 4
            sigma[i] = order.apart(p, i) + order.apart(i, p)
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
    s.text(20, 68, String("Red: the past of p (", count[1], "). Green: its future (", count[2], "). Blue: spacelike (", count[4], "). Grey: branchlike (", count[0], ")."), 12, INK, "start")
    for t in range(last + 1):
        var y = top + tall * Float64(t)
        s.line(52, y, width - 20, y, INK, 0.4, "1 5", 0.3)
        s.text(20, y + 4, String("t = ", t), 11, INK, "start")
    var colours: List[String] = [INK, RED, GREEN, ORANGE, BLUE]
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
        if kind[i] == 4:
            s.text(px + 4.5, py - 4, String(sigma[i]), 8, BLUE, "start")
        if i == p:
            s.text(px + 9, py - 6, "p", 13, ORANGE, "start", True)
    var foot = top + tall * Float64(last) + 30
    var notes: List[String] = [
        "A circle is an event: a move, with the past that caused it. Solid link: the walk's previous move. Dashed: the edge walked.",
        "Timelike: joined by a chain going down; number: the longest, tau. Branchlike: jumps from different roots, so no history has both.",
        "Spacelike: the rest; number: sigma = a + b, the longest chains in each past outside the other. Arrows are birth arrows.",
        "Pasts are read off labels: checked against the graphs to G5, conjectured beyond.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 19 * Float64(i), notes[i], 12, INK, "start")
    save(s, "figures/causal/spacetime.svg", Int(width), Int(foot + 83))
    var late = 0
    for i in range(n):
        late += Int(far[i] > 0 and far[i] < order.t[i] - order.t[p])
    print(n, "events; p into", name, ": past", count[1], "future", count[2], "spacelike", count[4], "branchlike", count[0], "; chain shorter than the difference in t:", late)
    var mine = order.past[p].copy()
    over_total(order.events, mine, 5)
