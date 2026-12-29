"""Total unfoldings of the one-repeat rules, and the two clocks
(docs/other-rules/total-unfolding-rules.md).

Run from research/:

    mojo run -I mojo mojo/draw_variants.mojo

A walk ends on its first repeated node (the current rule), its first repeated
birth node among its edges, or whichever of the two comes first. Each is drawn with the clock kept and with it reset at every jump. The
two figures a note shows go to figures/total/, the rest to build/.
"""

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN, PURPLE
from figures.render import save
from figures.total_layout import draw_columns
from unfolding.graph import Graph, Unfolding, unfold
from unfolding.repeats import Rule, Runs, EdgeBirth, Both
from unfolding.total import total_under


def variant[R: Rule](
    name: String, rule: R, ends: String, depth: Int, path: String, keep: Bool, named: Bool = False,
) raises:
    """One rule's merged total unfolding, labels of length below `depth`."""
    var levels = total_under(depth, rule, keep)
    var total = 0
    for level in levels:
        total += level.size()
    print(name, "keep" if keep else "reset", "to G", depth, ":", total, "nodes")
    var clock = "Down is time." if keep else "Down is the clock, which each jump resets to 0."
    var label = "time" if keep else "clock reading"
    var notes: List[String] = [
        clock,
        String("A node's label is its column's name followed by its ", label, ". Arrows point at birth; colour: the G_k of the birth node."),
        "The jump from a node is not drawn: it lands on the top node of the column with that node's name.",
    ]
    draw_columns(
        levels, depth, String("To G", depth, ": a walk ends on its first repeated ", ends),
        notes, path, "t = " if keep else "d = ", named,
    )


struct Jumped(Movable):
    """A graph some walk has jumped onto."""

    var graph: Unfolding
    var start: Int
    """The moves made when the walk arrives at its root: jumps cost a move."""
    var jumps: Int
    var name: String

    def __init__(out self, var graph: Unfolding, start: Int, jumps: Int, var name: String):
        self.graph = graph^
        self.start = start
        self.jumps = jumps
        self.name = name^


def clocks(path: String) raises:
    """One set of graphs under three clocks: jumps costing a move, jumps free,
    and a clock reset at each jump. Nodes of one time under the first are
    joined, to show what the other two do to them."""
    var two = unfold(Graph(1), 0)
    var three = unfold(two.graph, 0)
    var jumped = List[Jumped]()
    jumped.append(Jumped(unfold(Graph(1), 0), 1, 1, "G2"))
    jumped.append(Jumped(unfold(two.graph, 0), 2, 2, "G3"))
    for u in [0, 2, 4]:
        # [1] was entered at move 1, so this G3 starts at move 2
        jumped.append(Jumped(unfold(three.graph, u), 2 + three.depth[u] + 1, 3, String("G4 from node ", u)))

    var shown: List[Int] = [3, 4, 5]
    var colours: List[String] = [BLUE, ORANGE, GREEN]
    var titles: List[String] = [
        "Jumps cost 1: moves since the start",
        "Jumps cost 0: steps along graphs since the start",
        "Reset: steps since the jump onto this graph",
    ]
    var axes: List[String] = ["t = ", "t = ", "d = "]
    var dx = 17.0
    var tall = 30.0
    var left = List[Float64]()
    var at = 76.0
    for j in range(len(jumped)):
        left.append(at)
        var wide = 0
        for v in jumped[j].graph.vertex:
            wide = max(wide, v)
        at += max(dx * Float64(wide) + 46.0, 112.0)

    var s = Scene()
    s.text(20, 26, "What the clock does to simultaneity", 16, INK, "start", True)
    var top = 62.0
    for panel in range(3):

        def row(j: Int, a: Int) {imm jumped, imm panel} -> Int:
            var d = jumped[j].graph.depth[a]
            if panel == 2:
                return d
            return d + jumped[j].start - (jumped[j].jumps if panel == 1 else 0)

        def px(j: Int, v: Int) {imm left, imm dx} -> Float64:
            return left[j] + dx * Float64(v)

        var low = 1000
        var high = 0
        for j in range(len(jumped)):
            for a in range(jumped[j].graph.graph.size()):
                low = min(low, row(j, a))
                high = max(high, row(j, a))
        s.text(20, top, titles[panel], 13, INK, "start", True)
        var y0 = top + 40 - tall * Float64(low)
        for j in range(len(jumped)):
            s.text(px(j, 0) - 4, top + 20, jumped[j].name, 10, INK, "start")
        for r in range(low, high + 1):
            s.text(20, y0 + tall * Float64(r) + 4, String(axes[panel], r), 11, INK, "start")
        # one time of the first clock, joined from each graph to the next
        for i in range(len(shown)):
            var lastx = 0.0
            var lasty = 0.0
            var any = False
            for j in range(len(jumped)):
                ref g = jumped[j].graph
                for a in range(g.graph.size()):
                    if g.depth[a] + jumped[j].start != shown[i]:
                        continue
                    var x = px(j, g.vertex[a])
                    var y = y0 + tall * Float64(row(j, a))
                    if any:
                        s.line(lastx, lasty, x, y, colours[i], 1.8, "", 0.8)
                    any = True
                    lastx = x
                    lasty = y
        for j in range(len(jumped)):
            ref g = jumped[j].graph
            for a in range(g.graph.size()):
                var colour = INK
                for i in range(len(shown)):
                    if g.depth[a] + jumped[j].start == shown[i]:
                        colour = colours[i]
                for b in g.graph.adj[a]:
                    if g.depth[b] == g.depth[a] + 1:
                        s.line(px(j, g.vertex[a]), y0 + tall * Float64(row(j, a)), px(j, g.vertex[b]), y0 + tall * Float64(row(j, b)), INK, 0.6, "", 0.45)
                s.circle(px(j, g.vertex[a]), y0 + tall * Float64(row(j, a)), 3.5, colour, 2.0)
        top = y0 + tall * Float64(high) + 44
    for i in range(len(shown)):
        var x = 20.0 + 190.0 * Float64(i)
        s.line(x, top - 4, x + 26, top - 4, colours[i], 2.0)
        s.text(x + 32, top, String("t = ", shown[i], " under the first"), 12, colours[i], "start")
    var notes: List[String] = [
        "Each cluster is a graph a walk jumped onto, the same five in every panel. A lone node has the clock of its jump.",
        "G3 is the graph of history 0, 0; its nodes are the columns of the G4s.",
    ]
    for i in range(len(notes)):
        s.text(20, top + 22 + 18 * Float64(i), notes[i], 12, INK, "start")
    save(s, path, Int(max(at + 10, 660.0)), Int(top + 58))


def main() raises:
    clocks("figures/total/clocks.svg")
    var both = Both(Runs(1), EdgeBirth())
    for keep in [True, False]:
        var suffix = "" if keep else "-reset"
        var build = String("build/figures/total/")
        variant("node", Runs(1), "node", 5, build + "node-g5" + suffix + ".svg", keep)
        variant("edge", EdgeBirth(), "edge (by birth node)", 3, build + "birth-g3" + suffix + ".svg", keep, True)
        var shown = "figures/total/birth-g4.svg" if keep else "build/figures/total/birth-g4-reset.svg"
        variant("edge", EdgeBirth(), "edge (by birth node)", 4, shown, keep)
        variant("both", both, "node or edge", 5, build + "both-g5" + suffix + ".svg", keep)
