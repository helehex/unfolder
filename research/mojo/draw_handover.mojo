"""One edge and the step that walks it, on the clock kept through a jump and on
a reset one (docs/rule/causal.md, "What a graph remembers of its jump").

    mojo run -I mojo mojo/draw_handover.mojo
"""

from figures.scene import Scene, INK, ORANGE
from figures.render import save
from unfolding.handover import Handover, Causes, Stage, first, jump, KEPT, RESET

comptime U = 2
"""The node of G3 jumped from: one step down, with a step still to take."""
comptime B = 3
"""A neighbour of U one layer deeper, on the other vertex of G2."""
comptime R = 6.0
comptime ROW = 62.0
comptime TOP = 122.0


def earlier(a: String, b: String) raises -> Bool:
    """The first entry that differs is smaller in a: the birth direction."""
    var x = a.split(", ")
    var y = b.split(", ")
    for i in range(min(len(x), len(y))):
        if x[i] != y[i]:
            return atol(x[i]) < atol(y[i])
    return False


def arrow(
    mut s: Scene,
    g: Stage,
    x: List[Float64],
    a: Int,
    b: Int,
    walked: Bool,
) raises:
    var from_ = a
    var to = b
    if not earlier(g.labels[a], g.labels[b]):
        from_ = b
        to = a
    s.edge(
        x[from_],
        TOP + ROW * Float64(g.reading[from_]),
        x[to],
        TOP + ROW * Float64(g.reading[to]),
        R,
        ORANGE if walked else INK,
        2.2 if walked else 1.2,
    )


def node(mut s: Scene, g: Stage, x: Float64, i: Int, name: String, dead: Bool):
    var y = TOP + ROW * Float64(g.reading[i])
    s.circle(x, y, R, INK, 1.2, "", dead)
    if name != "":
        # b and b' have an edge leaving up and right: name them below.
        var dy = 18.0 if name.startswith("b") else -6.0
        s.text(
            x + 11,
            y + dy,
            String(name, " [", g.labels[i], "]"),
            12,
            INK,
            "start",
        )


def panel(
    mut s: Scene, rule: Handover, left: Float64, title: String, note: String
) raises:
    var causes = Causes()
    var g2 = jump(rule, first(), 0, causes)
    var g3 = jump(rule, g2, 0, causes)
    var g4 = jump(rule, g3, U, causes)
    s.text(left, 58, title, 14, INK, "start", True)
    s.text(left, 76, note, 12, INK, "start")
    s.text(left + 40, 100, "G3", 13)
    s.text(left + 270, 100, "G4, one step of it", 13)

    # G3: columns are the two vertices of G2.
    var x: List[Float64] = [left, left, left + 80, left, left + 80]
    var adj = g3.graph.adj.copy()
    for a in range(g3.graph.size()):
        for b in adj[a]:
            if a < b:
                arrow(s, g3, x, a, b, a == U and b == B)
    for i in range(g3.graph.size()):
        var name = String("u") if i == U else (
            String("b") if i == B else String("")
        )
        node(s, g3, x[i], i, name, i != 0 and i != U)

    # G4: its root over u, and the step to the node over b.
    var child = -1
    for i in range(g4.graph.size()):
        if g4.depth[i] == 1 and g4.labels[i].startswith(g3.labels[B] + ", "):
            child = i
    var wide = List[Float64](length=g4.graph.size(), fill=0.0)
    wide[0] = left + 310
    wide[child] = left + 230
    arrow(s, g4, wide, 0, child, True)
    node(s, g4, wide[0], 0, "u'", False)
    node(s, g4, wide[child], child, "b'", False)

    # From the edge to the step that walks it.
    var y1 = TOP + ROW * Float64(g3.reading[U] + g3.reading[B]) / 2
    var y2 = TOP + ROW * Float64(g4.reading[0] + g4.reading[child]) / 2
    s.edge(left + 40, y1, left + 270, y2, 9.0, ORANGE, 1.2, 9.0, "6 4")


def main() raises:
    var s = Scene()
    s.text(
        20,
        26,
        "Jump from u in G3, then step: the step needs the edge u–b of G3",
        16,
        INK,
        "start",
        True,
    )
    for t in range(6):
        var y = TOP + ROW * Float64(t)
        s.line(50, y, 940, y, INK, 0.4, "1 5", 0.4)
        s.text(20, y + 4, String("t = ", t), 12, INK, "start")
    panel(
        s,
        Handover(KEPT, 1),
        90,
        "clock kept: G4 starts at t(u) + 1",
        "the edge is made at 4, walked at 5",
    )
    panel(
        s,
        Handover(RESET, 0),
        540,
        "clock reset: G4 starts at 0",
        "walked at 1, but only made at 2",
    )
    var foot = TOP + ROW * 5 + 40
    s.line(20, foot - 4, 48, foot - 4, ORANGE, 1.2, "6 4")
    s.text(
        56,
        foot,
        (
            "cause to effect: an edge, and the step that walks it. Downward is"
            " causal."
        ),
        13,
        INK,
        "start",
    )
    s.text(
        20,
        foot + 20,
        (
            "Solid arrows are birth arrows. A column is a vertex of the graph"
            " before. The rest of G4 is left out."
        ),
        13,
        INK,
        "start",
    )
    s.dead_key(20, foot + 42)
    save(s, "figures/causal/handover.svg", 960, Int(foot + 56))
