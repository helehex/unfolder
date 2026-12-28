"""Total unfoldings of the one-repeat rules, and the two clocks
(docs/total-unfolding-rules.md).

Run from research/:

    mojo run -I mojo mojo/draw_variants.mojo

A walk repeats once: a node (the current rule), an edge, edges born at one
node counting as the same, or either of the two. Each is drawn with the clock kept and with it reset at every jump. The
two figures a note shows go to figures/total/, the rest to build/.
"""

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN, PURPLE
from figures.render import save
from figures.total_layout import draw_columns
from unfolding.graph import Graph, Unfolding, unfold
from unfolding.repeats import Rule, Runs, Birth, Both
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


@fieldwise_init
struct Jumped(Movable):
    """The graph a jump from one node starts, and when it starts."""

    var graph: Unfolding
    var start: Int


def clocks(path: String) raises:
    """Every jump from one graph, G3, under both clocks. A graph starts one move
    after the node it was jumped from, so resetting slides each one up by its own
    amount: nodes of one time, joined here, no longer share a row."""
    var two = unfold(Graph(1), 0)
    var three = unfold(two.graph, 0)
    var width = three.graph.size()
    # [1] was entered at move 1, so G3 starts at move 2
    var jumped = List[Jumped]()
    for u in range(width):
        jumped.append(Jumped(unfold(three.graph, u), 2 + three.depth[u] + 1))

    var shown: List[Int] = [6, 7, 8]
    var colours: List[String] = [BLUE, ORANGE, GREEN]
    var dx = 15.0
    var tall = 30.0
    var each = dx * Float64(width - 1) + 46.0

    def px(u: Int, v: Int) {imm dx, imm each} -> Float64:
        return 76.0 + each * Float64(u) + dx * Float64(v)

    var s = Scene()
    s.text(20, 26, "Resetting the clock at a jump changes which events are simultaneous", 16, INK, "start", True)
    var top = 62.0
    for panel in range(2):
        var kept = panel == 0

        def row(j: Int, a: Int) {imm jumped, imm kept} -> Int:
            var d = jumped[j].graph.depth[a]
            return d + jumped[j].start if kept else d

        var low = 1000
        var high = 0
        for u in range(width):
            for a in range(jumped[u].graph.graph.size()):
                low = min(low, row(u, a))
                high = max(high, row(u, a))
        s.text(20, top, "One clock: moves since the start" if kept else "Reset: moves since the jump onto the graph", 13, INK, "start", True)
        var y0 = top + 40 - tall * Float64(low)
        for u in range(width):
            s.text(px(u, 0) - 4, top + 22, String("from node ", u), 10, INK, "start")
        for r in range(low, high + 1):
            s.text(20, y0 + tall * Float64(r) + 4, String("t = " if kept else "d = ", r), 11, INK, "start")
        # one time, joined from each graph to the next
        for i in range(len(shown)):
            var lastx = 0.0
            var lasty = 0.0
            var any = False
            for u in range(width):
                ref g = jumped[u].graph
                for a in range(g.graph.size()):
                    if g.depth[a] + jumped[u].start != shown[i]:
                        continue
                    var x = px(u, g.vertex[a])
                    var y = y0 + tall * Float64(row(u, a))
                    if any:
                        s.line(lastx, lasty, x, y, colours[i], 1.8, "", 0.8)
                    any = True
                    lastx = x
                    lasty = y
        for u in range(width):
            ref g = jumped[u].graph
            for a in range(g.graph.size()):
                var colour = INK
                for i in range(len(shown)):
                    if g.depth[a] + jumped[u].start == shown[i]:
                        colour = colours[i]
                for b in g.graph.adj[a]:
                    if g.depth[b] == g.depth[a] + 1:
                        s.line(px(u, g.vertex[a]), y0 + tall * Float64(row(u, a)), px(u, g.vertex[b]), y0 + tall * Float64(row(u, b)), INK, 0.6, "", 0.45)
                s.circle(px(u, g.vertex[a]), y0 + tall * Float64(row(u, a)), 3.5, colour, 2.0)
        top = y0 + tall * Float64(high) + 44
    for i in range(len(shown)):
        var x = 20.0 + 100.0 * Float64(i)
        s.line(x, top - 4, x + 26, top - 4, colours[i], 2.0)
        s.text(x + 32, top, String("t = ", shown[i]), 12, colours[i], "start")
    var notes: List[String] = [
        "Each cluster is U(G3, u), the graph a jump from node u of G3 starts; its columns are the nodes of G3.",
        "The history is 0, 0: G3 starts at t = 2, and the jump from u at one more than the time of u.",
    ]
    for i in range(len(notes)):
        s.text(20, top + 22 + 18 * Float64(i), notes[i], 12, INK, "start")
    save(s, path, Int(max(px(width - 1, width - 1) + 30, 640.0)), Int(top + 58))


def main() raises:
    clocks("figures/total/clocks.svg")
    var both = Both(Runs(1), Birth())
    for keep in [True, False]:
        var suffix = "" if keep else "-reset"
        var build = String("build/figures/total/")
        variant("node", Runs(1), "node", 5, build + "node-g5" + suffix + ".svg", keep)
        variant("edge", Birth(), "edge (by birth node)", 3, build + "birth-g3" + suffix + ".svg", keep, True)
        var shown = "figures/total/birth-g4.svg" if keep else "build/figures/total/birth-g4-reset.svg"
        variant("edge", Birth(), "edge (by birth node)", 4, shown, keep)
        variant("both", both, "node or edge", 5, build + "both-g5" + suffix + ".svg", keep)
