"""A spacetime diagram of the unfolder, from causal pasts (docs/causal.md).

    mojo run -I mojo mojo/draw_spacetime.mojo          # around a walk of 3 moves
    mojo run -I mojo mojo/draw_spacetime.mojo 8 3      # of 8 moves, seed 3

The past of a walk is its smallest enabling: the steps and jumps it cannot be
made without. Take one walk p. Every other walk's past Q is placed by what it
has that P lacks, b events, and what it lacks, a events: down is b - a, the
difference in size. If one past holds the other the two are timelike, and across
is the new steps less the new jumps; otherwise they are spacelike, across is
a + b, on both sides alike. Either way tau^2 = (down^2 - across^2) / 4. So
related pasts fall in the light cone and unrelated ones outside it. Every walk
with no graph past G5 is used. Written to build/figures/spacetime.svg.
"""

from std.math import log, sqrt
from std.random import random_ui64, seed
from std.sys import argv

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN, PURPLE
from figures.render import save
from unfolding.causal import Causal
from unfolding.history import every_walk
from unfolding.total import list_text


struct Pasts(Movable):
    """The distinct pasts of every walk, one flag for each event."""

    var past: List[List[Bool]]
    var jump: List[Bool]
    """Whether each event is a jump."""
    var chosen: Int
    var name: String
    """The labels walk p passes."""

    def __init__(out self, levels: Int, moves: Int, which: Int) raises:
        var walks = every_walk(levels)
        var q = Causal()
        var taken = List[List[Int]]()
        for w in walks:
            taken.append(q.follow(w))
        var makings = q.makings()
        self.jump = List[Bool]()
        for e in q.events:
            self.jump.append(e.jump)
        var long = List[Int]()  # the walks of the wanted length
        for i in range(len(walks)):
            if len(walks[i]) == moves + 1:
                long.append(i)
        if not long:
            raise Error("no walk of " + String(moves) + " moves")
        seed(which)
        var mine = long[Int(random_ui64(0, UInt64(len(long) - 1)))]
        self.name = String("")
        for i in range(1, len(walks[mine])):
            self.name += list_text(walks[mine][i]).replace(" ", "")
        self.past = List[List[Bool]]()
        self.chosen = -1
        var seen = Dict[String, Int]()
        for i in range(len(walks)):
            var sets = q.enabling(taken[i], makings)
            if len(sets) != 1:
                raise Error("a walk with more than one smallest past")
            var row = List[Bool](length=len(q.events), fill=False)
            for e in sets[0]:
                row[e] = True
            var key = String("")
            for e in range(len(row)):
                if row[e]:
                    key += String(e, " ")
            if key not in seen:
                seen[key] = len(self.past)
                self.past.append(row^)
            if i == mine:
                self.chosen = seen[key]

    def place(self, i: Int) -> Tuple[Int, Int, Bool]:
        """(across, down, related) of past i, from the chosen one."""
        ref p = self.past[self.chosen]
        ref q = self.past[i]
        var a = 0
        var b = 0
        var steps = 0  # of the events in one past only
        var jumps = 0
        for e in range(len(p)):
            if p[e] == q[e]:
                continue
            a += Int(p[e])
            b += Int(q[e])
            jumps += Int(self.jump[e])
            steps += Int(not self.jump[e])
        if a and b:
            return (a + b, b - a, False)
        var across = steps - jumps
        return (across if b else -across, b - a, True)


def main() raises:
    var args = argv()
    var moves = atol(args[1]) if len(args) > 1 else 3
    var which = atol(args[2]) if len(args) > 2 else 1
    var pasts = Pasts(5, moves, which)

    # how many pasts at each place
    var count = Dict[String, Int]()
    var places = List[Tuple[Int, Int, Bool]]()
    var wide = 0
    var up = 0
    var low = 0
    var kinds: List[Int] = [0, 0, 0]  # before, after, spacelike
    for i in range(len(pasts.past)):
        if i == pasts.chosen:
            continue
        var at = pasts.place(i)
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

    s.text(20, 28, "Spacetime of the unfolder around one walk p, from causal pasts", 18, INK, "start", True)
    s.text(20, 50, String("p: []", pasts.name), 12, ORANGE, "start")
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
    # each curve's value, where it crosses the middle
    for tau in [5, 10]:
        if 2 * tau <= low:
            s.text(px(0), py(Float64(2 * tau)) - 4, String("τ² = ", tau * tau), 10, GREEN, "middle")
        if 2 * tau <= wide:
            for sx in [-1.0, 1.0]:
                s.text(px(sx * Float64(2 * tau)), py(Float64(up)) - 6, String("−", tau * tau), 10, GREEN, "middle")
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
    ]
    for i in range(len(notes)):
        s.text(20, foot + 19 * Float64(i), notes[i], 12, INK, "start")
    save(s, "build/figures/spacetime.svg", Int(max(px(Float64(wide)) + 40, 800.0)), Int(foot + 66))
    print(len(pasts.past), "pasts; from p:", kinds[0], "before,", kinds[1], "after,", kinds[2], "spacelike")
    print("across to", wide, ", down", up, "to", low)
