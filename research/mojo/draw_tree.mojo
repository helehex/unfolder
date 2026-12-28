"""The nodes of G1 to Gn and the edges of G2 to G(n+1), over every history, each
edge under what its step crossed: an edge of the graph before, or for a stay a
node. So the edges with one birth node form the trees under that node.

It is drawn twice: unmerged, and with nodes and edges of one label merged.

    mojo run -I mojo mojo/draw_tree.mojo [n, default 3]
"""

from std.sys import argv

from figures.birth_layout import Figure, colour, SLOT, TICK, TOP
from figures.render import save
from figures.scene import Scene, INK
from unfolding.causal import Causal


def draw(q: Causal, levels: Int, merged: Bool, path: String) raises:
    var f = Figure(merged)
    f.build(q, levels, List[Bool](length=len(q.events), fill=True))
    var slot = 0
    f.place(0, slot)
    var last = 0
    var boxes = 0
    for item in f.items:
        last = max(last, item.time)
        boxes += Int(item.event >= 0)

    var s = Scene()
    var width = 90.0 + SLOT * Float64(slot) + 20
    var title = String("Nodes to G", levels, " and edges to G", levels + 1, ", every history")
    if merged:
        title += ", merged by label"
    s.text(20, 28, title, 17, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + TICK * Float64(t)
        s.line(60, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("t = ", t), 12, INK, "start")
    f.paint(s, q, List[Bool](length=len(q.events), fill=False))

    var foot = TOP + TICK * Float64(last) + 50
    var x = 20.0
    for k in range(1, levels + 2):
        s.line(x, foot, x + 28, foot, colour(k), 2.4)
        s.text(x + 36, foot + 4, String("G", k), 13, colour(k), "start")
        x += 90
    var notes: List[String] = [
        "Circle: a node (dashed: a lasso). Box: an edge [x][y] of one graph (under it, its root), halfway between the times of x and y.",
        "Colour arrow: from what a step crossed (an edge, or for a stay a node) to the edge it made. It is the edge's parent.",
        "Grey arrows: from x to the box to y, the two ends of an edge or a jump (dashed). Down is time. Jumps into the last graph are left out.",
        "The same labels twice are two different nodes or edges, of different histories.",
    ]
    if merged:
        notes[0] = "Circle: a node label (dashed: a lasso in every history). Box: an edge label [x][y], halfway between the times of x and y."
        notes[3] = "Each arrow is real in some history. Shapes side by side need not exist in the same one."
    for i in range(len(notes)):
        s.text(20, foot + 26 + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(max(width, 900.0)), Int(foot + 106))
    print(path, ":", len(f.items) - boxes, "nodes,", boxes, "boxes,", len(f.birth) // 2, "parent arrows")


def main() raises:
    var args = argv()
    var levels = atol(args[1]) if len(args) > 1 else 3
    var q = Causal()
    q.every(levels + 1)
    draw(q, levels, False, "figures/causal/birth-tree.svg")
    draw(q, levels, True, "figures/causal/birth-tree-merged.svg")
