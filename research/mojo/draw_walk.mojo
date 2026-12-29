"""One random walk, every open move equally likely, and its causal past, on the
total unfolding to G4 merged by label. Each edge is an event: its box holds its
two ends, the one its birth arrow leaves over the one it points to. Orange: the
walk. Blue: what it needs besides, its minimal enabling.

    mojo run -I mojo mojo/draw_walk.mojo [seed [figure.svg]]

With a figure named, the walk over the total unfolding is drawn there, and
nothing else. By default it is the walk of docs/rule/causal.md.
"""

from std.math import sqrt
from std.random import seed
from std.sys import argv

from figures.labels import Labeller
from figures.render import save
from figures.scene import Scene, INK, BLUE, ORANGE
from figures.total_layout import born_back, layout
from unfolding.causal import Causal
from unfolding.lazy import walk_within
from unfolding.total import Level, total_unfolding, list_text, time

comptime DEPTH = 4
comptime WALK = 233


def figure(
    levels: List[Level], walk: List[String], roots: List[String],
    q: Causal, taken: List[Int], path: String,
) raises:
    var top = 100.0
    var tall = 140.0
    var place = layout(levels, len(levels), 90.0, 150.0, 190.0)
    var y = List[List[Float64]]()
    var deepest = 0
    for k in range(len(levels)):
        var ys = List[Float64]()
        for word in levels[k].words:
            deepest = max(deepest, time(word))
            ys.append(top + tall * Float64(time(word)))
        y.append(ys^)

    # the walk's step number on each edge it takes, both ways round
    var steps = Dict[String, String]()
    var visited = Dict[String, Bool]()
    visited[walk[0]] = True
    for i in range(1, len(walk)):
        visited[walk[i]] = True
        for key in [walk[i - 1] + walk[i], walk[i] + walk[i - 1]]:
            steps[key] = String(i) if key not in steps else steps[key] + "," + String(i)

    # the events the walk needs and does not take, and for each event of its
    # past the edge it walked
    var sets = q.grounded(q.enabling(taken, q.makings()))
    if len(sets) != 1:
        raise Error("this walk has more than one causal past")
    var past = Dict[String, Int]()
    for i in sets[0]:
        if i:
            var names = q.names(i)
            past[names[0] + names[1]] = i

    var lab = Labeller()
    var from_ = List[String]()  # earlier in time: the input
    var to = List[String]()
    var dashes = List[String]()

    def add(k: Int, a: Int, m: Int, b: Int, dash: String) raises {mut lab, mut from_, mut to, mut dashes, imm y, imm place, imm levels}:
        ref u = levels[k].words[a]
        ref v = levels[m].words[b]
        var back = born_back(u, v)
        if back:
            lab.add(place.x[m][b], y[m][b], place.x[k][a], y[k][a])
        else:
            lab.add(place.x[k][a], y[k][a], place.x[m][b], y[m][b])
        from_.append(list_text(v) if back else list_text(u))
        to.append(list_text(u) if back else list_text(v))
        dashes.append(dash)

    for k in range(len(levels)):
        for e in range(len(levels[k].from_) if k + 1 < len(levels) else 0):
            add(k, levels[k].from_[e], k + 1, levels[k].to[e], "7 4")
        for e in range(len(levels[k].tail)):
            add(k, levels[k].tail[e], k, levels[k].head[e], "")

    var s = Scene()
    var width = place.end - 40
    var foot = top + tall * Float64(deepest) + 50
    s.text(20, 28, "A random walk (orange) and its causal past (blue), on the total unfolding to G4", 17, INK, "start", True)
    for t in range(deepest + 1):
        s.line(60, top + tall * Float64(t), width, top + tall * Float64(t), INK, 0.4, "1 5", 0.35)
        s.text(20, top + tall * Float64(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(len(levels)):
        s.text(place.heads[k], 62, String("G", k + 1), 15, INK, "middle", True)
    var walked = 0
    var needed = 0
    var box = Dict[Int, Int]()  # event of the past -> its edge in the drawing
    var mid = List[List[Float64]]()
    for e in range(len(from_)):
        var key = from_[e] + to[e]
        var on = key in steps
        var cause = not on and key in past
        var color = ORANGE if on else BLUE if cause else INK
        var at = lab.boxed(
            s, e, from_[e].replace(" ", ""), to[e].replace(" ", ""), 5,
            color, color, 2.4 if on or cause else 0.6, 8.0 if on or cause else 5.0, dashes[e],
        )
        mid.append([at[0], at[1], at[2]])
        if key in past:
            box[past[key]] = e
        walked += Int(on)
        needed += Int(cause)
        if on:
            s.text(at[0] - at[2] - 3, at[1] + 4, steps[key], 13, ORANGE, "end", True)
    if walked != len(walk) - 1 or walked + needed != len(past):
        raise Error("an edge of the walk or its past is not in the drawing")
    # from the edge walked to the event that walks it: cause above, effect below
    for entry in box.items():
        var w = q.events[entry.key].walked
        if w < 0:
            continue
        ref a = mid[box[w]]
        ref b = mid[entry.value]
        if a[1] >= b[1]:
            raise Error("a cause is drawn below its effect")
        var dx = b[0] - a[0]
        var dy = b[1] - a[1]
        var f = 16.0 / sqrt(dx * dx + dy * dy)
        s.edge(a[0] + dx * f, a[1] + dy * f, b[0] - dx * f, b[1] - dy * f, 0, BLUE, 1.2, 7.0, "2 3")
    for k in range(len(levels)):
        for a in range(levels[k].size()):
            var name = list_text(levels[k].words[a])
            var on = name in visited
            s.circle(place.x[k][a], y[k][a], 5, ORANGE if on else INK, 3.0 if on else 1.2)
            s.text(place.x[k][a] + 7, y[k][a] - 5, name.replace(" ", ""), 8, INK, "start")

    var history = String("One history: G1 is one vertex")
    for i in range(len(roots)):
        history += String(", G", i + 2, " = U(G", i + 1, ", ", roots[i], ")")
    var notes: List[String] = [
        history + ".",
        "Orange: the walk, its moves numbered. It ends where its next move would jump into G5.",
        "Blue: the causal past, the other edges the walk cannot be made without. Dotted: from an edge to the step that walks it.",
        "Box: the edge's two ends, the birth arrow going from the top one to the bottom one. Dashed: a jump. Down is time.",
        "Arrows point at birth, not along the walk: follow the numbers.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width + 30, 760.0)), Int(foot + 110))


def causes(q: Causal, event: List[Int], path: String) raises:
    """The walk's steps as events, one column per G_k, with the edge each one
    walks in the graph before (unfolding/causal.mojo)."""
    var s = Scene()
    s.text(20, 28, "Why the walk could take each step", 17, INK, "start", True)
    var x = List[Float64]()
    var y = List[Float64]()
    for i in range(len(event)):
        ref e = q.events[event[i]]
        x.append(130.0 + 150.0 * Float64(e.level - 2))
        y.append(100.0 + 85.0 * Float64(i))
    for k in range(2, len(q.graphs) + 1):
        s.text(130.0 + 150.0 * Float64(k - 2), 58, String("G", k), 15, INK, "middle", True)

    def join(mut s: Scene, a: Int, b: Int, color: String, width: Float64, dash: String) {imm x, imm y}:
        var dx = x[b] - x[a]
        var dy = y[b] - y[a]
        var f = 24.0 / max(abs(dx), abs(dy))
        s.edge(x[a] + dx * f, y[a] + dy * f, x[b] - dx * f, y[b] - dy * f, 0, color, width, 7.0, dash)

    for i in range(len(event)):
        ref e = q.events[event[i]]
        if i:
            join(s, i - 1, i, ORANGE, 1.8, "7 4" if e.jump else "")
        for j in range(len(event)):
            if event[j] == e.walked:
                join(s, j, i, INK, 1.3, "2 3")
        var names = q.names(event[i])
        var l = x[i] - 22
        var r = x[i] + 22
        var t = y[i] - 22
        var b = y[i] + 22
        s.path(String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t), ORANGE, 1.8, "7 4" if e.jump else "")
        s.text(x[i], y[i] - 3, names[0].replace(" ", ""), 9, ORANGE)
        s.text(x[i], y[i] + 11, names[1].replace(" ", ""), 9, ORANGE)
        s.text(l - 8, y[i] + 4, String(i + 1), 13, ORANGE, "end", True)
    var foot = y[len(y) - 1] + 56
    var notes: List[String] = [
        "Orange: the walker had to be there (dashed: a jump).",
        "Dotted: the edge a step walks, in the graph before.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, 500, Int(foot + 40))


def main() raises:
    var args = argv()
    seed(atol(args[1]) if len(args) > 1 else WALK)
    var walk = walk_within(DEPTH)
    var q = Causal()
    var event = q.follow(walk)  # raises unless it is a walk of one history
    var roots = List[String]()
    for g in range(1, len(q.graphs)):
        roots.append(q.graphs[q.parent[g]].label(q.root[g]).replace(" ", ""))
    var names = List[String]()
    for word in walk:
        names.append(list_text(word))
    print(" ".join(names))
    print("roots:", " ".join(roots))
    var named = len(args) > 2
    var path = String(args[2]) if named else String("figures/causal/walk-on-total.svg")
    figure(total_unfolding(DEPTH), names, roots, q, event, path)
    if not named:
        causes(q, event, "build/figures/total/walk-causes.svg")
