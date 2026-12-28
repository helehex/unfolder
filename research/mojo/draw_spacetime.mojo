"""A spacetime diagram of the unfolder, from causal pasts (docs/causal.md).

    mojo run -I mojo mojo/draw_spacetime.mojo           # walks of at most 12 moves, p of 8
    mojo run -I mojo mojo/draw_spacetime.mojo 14 9 2    # of 14, p of 9, seed 2

The past of a walk is its smallest enabling: the steps and jumps it cannot be
made without. Take one walk p: of the walks of
so many moves, one furthest in interval from [], whose past has the most steps
times jumps. Every other walk's past Q is placed by
what it has that P lacks, b events, and what it lacks, a events: down is b - a,
the difference in size. If one past holds the other the two are timelike, and
across is the new steps less the new jumps; otherwise they are spacelike, across
is a + b, on both sides alike. Either way tau^2 = (down^2 - across^2) / 4. So
related pasts fall in the light cone and unrelated ones outside it. Written to
build/figures/spacetime.svg.
"""

from std.math import log, sqrt
from std.random import random_ui64, seed
from std.sys import argv

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN, PURPLE
from figures.render import save
from unfolding.pasts import Events, Walk, every_past
from unfolding.total import list_text


@fieldwise_init
struct Chosen(Movable):
    var labels: List[List[Int]]
    var past: List[Int]


def furthest(mut events: Events, moves: Int, which: Int) raises -> Chosen:
    """Of the walks of `moves` moves, one whose past has the most steps times
    jumps, picked by the seed among those."""
    var walks: List[Walk] = [Walk()]
    var paths: List[List[List[Int]]] = [List[List[Int]]()]
    var best = List[List[List[Int]]]()
    var pasts = List[List[Int]]()
    var most = -1
    while walks:
        var walk = walks.pop()
        var labels = paths.pop()
        if len(labels) == moves:
            var steps = 0
            for e in walk.past:
                steps += Int(not events.jump[e])
            var square = steps * (len(walk.past) - steps)
            if square > most:
                most = square
                best.clear()
                pasts.clear()
            if square == most:
                best.append(labels^)
                pasts.append(walk.past.copy())
            continue
        var open = walk.walker.moves()
        for i in range(len(open) + 1):
            var next = walk.copy()
            next.take(events, open, i)
            var more = labels.copy()
            more.append(next.walker.label())
            walks.append(next^)
            paths.append(more^)
    if not best:
        raise Error("no walk of " + String(moves) + " moves")
    seed(which)
    var i = Int(random_ui64(0, UInt64(len(best) - 1)))
    return Chosen(best[i].copy(), pasts[i].copy())


struct Pasts(Movable):
    """The distinct pasts of every walk, and the walk p."""

    var events: Events
    var past: List[List[Int]]
    var mine: List[Bool]
    """Whether each event is in p's past."""
    var size: Int
    var steps: Int
    """The events of p's past that are steps."""
    var name: String
    """The labels walk p passes."""

    def __init__(out self, depth: Int, moves: Int, which: Int) raises:
        self.events = Events()
        self.past = every_past(self.events, depth)
        var walk = furthest(self.events, moves, which)
        self.name = String("[]")
        for label in walk.labels:
            self.name += list_text(label).replace(" ", "")
        self.mine = List[Bool](length=len(self.events.jump), fill=False)
        self.size = len(walk.past)
        self.steps = 0
        for e in walk.past:
            self.mine[e] = True
            self.steps += Int(not self.events.jump[e])

    def place(self, i: Int) -> Tuple[Int, Int, Bool]:
        """(across, down, related) of past i, from p's."""
        var common = 0
        var common_steps = 0
        var steps = 0
        for e in self.past[i]:
            var step = Int(not self.events.jump[e])
            steps += step
            if self.mine[e]:
                common += 1
                common_steps += step
        var a = self.size - common
        var b = len(self.past[i]) - common
        if a and b:
            return (a + b, b - a, False)
        # one holds the other: the new events are on one side only
        var new_steps = steps - self.steps
        var across = new_steps - (b - a - new_steps)
        return (across, b - a, True)


def main() raises:
    var args = argv()
    var depth = atol(args[1]) if len(args) > 1 else 12
    var moves = atol(args[2]) if len(args) > 2 else 8
    var which = atol(args[3]) if len(args) > 3 else 1
    var pasts = Pasts(depth, moves, which)

    # how many pasts at each place
    var count = Dict[String, Int]()
    var places = List[Tuple[Int, Int, Bool]]()
    var wide = 0
    var up = 0
    var low = 0
    var kinds: List[Int] = [0, 0, 0]  # before, after, spacelike
    for i in range(len(pasts.past)):
        var at = pasts.place(i)
        if at[0] == 0 and at[1] == 0:
            continue  # p's own past
        var across = at[0]
        var down = at[1]
        if at[2] and abs(across) > abs(down) or not at[2] and across <= abs(down):
            raise Error("the light cone does not part related pasts from unrelated")
        kinds[(1 if down > 0 else 0) if at[2] else 2] += 1
        for side in range(1 if at[2] else 2):
            var x = across if side == 0 else -across
            var key = String(x, " ", down)
            if key not in count:
                count[key] = 0
                places.append((x, down, at[2]))
            count[key] += 1
        wide = max(wide, abs(across))
        up = min(up, down)
        low = max(low, down)

    var unit = 15.0
    var left = 90.0 + unit * Float64(wide)  # across 0
    var top = 130.0 - unit * Float64(up)  # down 0
    var s = Scene()

    def px(x: Float64) {imm left, imm unit} -> Float64:
        return left + unit * x

    def py(t: Float64) {imm top, imm unit} -> Float64:
        return top + unit * t

    s.text(20, 28, String("Spacetime of the unfolder around one walk p, from every walk of at most ", depth, " moves"), 18, INK, "start", True)
    s.text(20, 50, String("p: ", pasts.name), 12, ORANGE, "start")
    s.text(20, 70, "Down: how many more events the past holds than p's. Circles count pasts.", 12, INK, "start")
    var t = up - up % 5
    while t <= low:
        s.line(52, py(Float64(t)), px(Float64(wide)), py(Float64(t)), INK, 0.4, "1 5", 0.3)
        s.text(20, py(Float64(t)) + 4, String("+" if t > 0 else "", t), 11, INK, "start")
        t += 5
    for side in range(2):
        var sx = 1.0 if side else -1.0
        for half in range(2):
            var end = Float64(low if half else -up)
            var far = min(end, Float64(wide))
            var sy = 1.0 if half else -1.0
            s.line(px(0), py(0), px(sx * far), py(sy * far), ORANGE, 1.2, "6 4")
    # equal intervals: down^2 - across^2 = 4 tau^2, one curve through each
    for square in [25, -25, 100, -100]:
        var c = Float64(4 * abs(square))
        for half in range(2):
            var sign = 1.0 if half else -1.0
            # along: the free coordinate, across for timelike and down for spacelike
            var lo = -Float64(wide)
            var hi = Float64(wide)
            if square < 0:
                lo = Float64(up)
                hi = Float64(low)
                if sqrt(c) > Float64(wide):
                    continue
            var parts = 96
            for i in range(parts):
                var u = lo + (hi - lo) * Float64(i) / Float64(parts)
                var v = lo + (hi - lo) * Float64(i + 1) / Float64(parts)
                var fu = sign * sqrt(u * u + c)
                var fv = sign * sqrt(v * v + c)
                if square > 0:
                    if min(fu, fv) >= Float64(up) and max(fu, fv) <= Float64(low):
                        s.line(px(u), py(fu), px(v), py(fv), GREEN, 0.9, "", 0.7)
                elif max(abs(fu), abs(fv)) <= Float64(wide):
                    s.line(px(fu), py(u), px(fv), py(v), GREEN, 0.9, "", 0.7)
    # each curve's value: in the middle for timelike, at its top end for spacelike
    for tau in [5, 10]:
        for down in [2 * tau, -2 * tau]:
            if up <= down <= low:
                s.text(px(0), py(Float64(down)) - 4, String("τ² = ", tau * tau), 10, GREEN, "middle")
        var x = sqrt(Float64(4 * tau * tau + up * up))
        if x <= Float64(wide):
            for side in [-1.0, 1.0]:
                s.text(px(side * x), py(Float64(up)) - 6, String("−", tau * tau), 10, GREEN, "middle")
    for at in places:
        var x = at[0]
        var down = at[1]
        var n = count[String(x, " ", down)]
        var r = 1.8 + 0.7 * log(Float64(n))
        s.circle(px(Float64(x)), py(Float64(down)), r, BLUE if at[2] else PURPLE, 1.3)
    s.circle(px(0), py(0), 6, ORANGE, 2.6)
    s.text(px(0) + 9, py(0) - 7, "p", 13, ORANGE, "start", True)

    var foot = py(Float64(low)) + 34
    var notes: List[String] = [
        "Blue: one past holds the other (timelike; on the dashed line only steps or only jumps are new). Across: new steps less new jumps.",
        "Purple: neither holds the other (spacelike). Across: the events in just one of the two; drawn on both sides alike.",
        "Green: the places with τ² = 25, 100 (timelike) and −25, −100 (spacelike), where τ² = (down² − across²) / 4.",
        "A past is read off the walk's labels. That it is the smallest one is checked to G5 and conjectured beyond.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 19 * Float64(i), notes[i], 12, INK, "start")
    save(s, "build/figures/spacetime.svg", Int(max(px(Float64(wide)) + 40, 800.0)), Int(foot + 85))
    print(len(pasts.past), "pasts; from p:", kinds[0], "before,", kinds[1], "after,", kinds[2], "spacelike")
    print("across to", wide, ", down", up, "to", low)
