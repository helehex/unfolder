"""One random walk, every open move equally likely, over the total unfolding to
G4 merged by label. Each edge carries its event: the node the step was made
from over the node it made.

    mojo run -I mojo mojo/draw_walk.mojo [seed]
"""

from std.random import random_ui64, seed
from std.sys import argv

from figures.history import Step, next_step
from figures.labels import Labeller
from figures.render import save
from figures.scene import Scene, INK, ORANGE
from figures.total_layout import born_back, layout
from unfolding.causal import Causal
from unfolding.lazy import Walker
from unfolding.total import Level, total_unfolding, list_text, time

comptime DEPTH = 4


def random_walk(depth: Int) raises -> List[List[Int]]:
    """The labels a walk passes, up to the jump that would leave G_depth."""
    var w = Walker()
    var out: List[List[Int]] = [w.label()]
    while True:
        var open = w.moves()
        var i = Int(random_ui64(0, UInt64(len(open))))
        if i == len(open) and len(w.label()) == depth - 1:
            return out^
        w.take(open, i)
        out.append(w.label())


def roots_of(walk: List[List[Int]]) raises -> List[String]:
    """Checks the walk against graphs built by the rule, and returns the roots of
    its one history: along each graph it follows edges and repeats no node, and
    each jump unfolds that graph about the node where the walk stands."""
    var g = Step()
    var at = 0
    var used: List[Int] = [0]
    var roots = List[String]()
    for i in range(1, len(walk)):
        var jump = len(walk[i]) > len(walk[i - 1])
        if jump:
            roots.append(list_text(walk[i - 1]).replace(" ", ""))
            g = next_step(g, at)
        var v = -1
        for u in range(g.size()):
            if list_text(g.times[u]) == list_text(walk[i]):
                v = u
        if v < 0:
            raise Error("not a node of the walk's graph: " + list_text(walk[i]))
        if jump:
            if g.depth[v] != 0:
                raise Error("a jump that does not land on the root")
            used = List[Int]()
        elif v in used or v not in g.graph().adj[at]:
            raise Error("a repeat, or not an edge: " + list_text(walk[i]))
        used.append(v)
        at = v
    return roots^


def figure(levels: List[Level], walk: List[String], roots: List[String], path: String) raises:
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
    var taken = Dict[String, String]()
    var visited = Dict[String, Bool]()
    visited[walk[0]] = True
    for i in range(1, len(walk)):
        visited[walk[i]] = True
        for key in [walk[i - 1] + walk[i], walk[i] + walk[i - 1]]:
            taken[key] = String(i) if key not in taken else taken[key] + "," + String(i)

    var lab = Labeller()
    var from_ = List[String]()  # earlier in time: the input
    var to = List[String]()
    var dashes = List[String]()

    def add(k: Int, a: Int, m: Int, b: Int, dash: String) raises {mut lab, mut from_, mut to, mut dashes, imm y, imm place, imm levels}:
        ref u = levels[k].words[a]
        ref v = levels[m].words[b]
        if born_back(u, v):
            lab.add(place.x[m][b], y[m][b], place.x[k][a], y[k][a])
        else:
            lab.add(place.x[k][a], y[k][a], place.x[m][b], y[m][b])
        var later = time(v) > time(u)
        from_.append(list_text(u) if later else list_text(v))
        to.append(list_text(v) if later else list_text(u))
        dashes.append(dash)

    for k in range(len(levels)):
        for e in range(len(levels[k].from_) if k + 1 < len(levels) else 0):
            add(k, levels[k].from_[e], k + 1, levels[k].to[e], "7 4")
        for e in range(len(levels[k].tail)):
            add(k, levels[k].tail[e], k, levels[k].head[e], "")

    var s = Scene()
    var width = place.end - 40
    var foot = top + tall * Float64(deepest) + 50
    s.text(20, 28, "One random walk over the total unfolding to G4", 17, INK, "start", True)
    for t in range(deepest + 1):
        s.line(60, top + tall * Float64(t), width, top + tall * Float64(t), INK, 0.4, "1 5", 0.35)
        s.text(20, top + tall * Float64(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(len(levels)):
        s.text(place.heads[k], 62, String("G", k + 1), 15, INK, "middle", True)
    var walked = 0
    for e in range(len(from_)):
        var key = from_[e] + to[e]
        var on = key in taken
        var color = ORANGE if on else INK
        var at = lab.boxed(
            s, e, from_[e].replace(" ", ""), to[e].replace(" ", ""), 5,
            color, color, 2.4 if on else 0.8, 8.0 if on else 5.0, dashes[e],
        )
        if on:
            walked += 1
            s.text(at[0] - at[2] - 3, at[1] + 4, taken[key], 13, ORANGE, "end", True)
    if walked != len(walk) - 1:
        raise Error("the walk retraced or left the drawing")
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
        "Orange: the walk, its steps numbered. It starts at [] and ends where its next move would jump into G5.",
        "Box: the edge's event, the input node on top of the output node. Dashed: a jump. Down is time.",
        "Arrows point at birth, not along the walk: follow the numbers.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width + 30, 760.0)), Int(foot + 90))


def causes(walk: List[String], roots: List[String], path: String) raises:
    """The walk's steps as events, one column per G_k, with the edge each one
    walks in the graph below (unfolding/causal.mojo)."""
    var q = Causal()
    var g = 0
    for root in roots:
        g = q.unfold(g, q.graphs[g].find(root))
    var event = List[Int]()  # the event of each step
    for i in range(1, len(walk)):
        for e in range(1, len(q.events)):
            var names = q.names(e)
            if names[0] == walk[i - 1] and names[1] == walk[i] or names[1] == walk[i - 1] and names[0] == walk[i]:
                event.append(e)
                break
    if len(event) != len(walk) - 1:
        raise Error("a step without an event")

    var s = Scene()
    s.text(20, 28, "Why the walk could take each step", 17, INK, "start", True)
    var x = List[Float64]()
    var y = List[Float64]()
    for i in range(len(event)):
        ref e = q.events[event[i]]
        x.append(130.0 + 150.0 * Float64(e.level - 2))
        y.append(100.0 + 85.0 * Float64(i))
    for k in range(2, len(roots) + 2):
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
    seed(atol(args[1]) if len(args) > 1 else 1)
    var walk = random_walk(DEPTH)
    var roots = roots_of(walk)
    var names = List[String]()
    for word in walk:
        names.append(list_text(word))
    print(" ".join(names))
    print("roots:", " ".join(roots))
    figure(total_unfolding(DEPTH), names, roots, "figures/total/walk-events.svg")
    causes(names, roots, "figures/total/walk-causes.svg")
