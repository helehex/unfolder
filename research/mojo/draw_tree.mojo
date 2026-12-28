"""The nodes of G1 to Gn and the edges of G2 to G(n+1), over every history, each
edge under what its step crossed: an edge of the graph before, or for a stay a
node. So the edges with one birth node form the trees under that node.

It is drawn twice: unmerged, and with nodes and edges of one label merged. Then
the total causal graph to G4: all nodes and edges, merged by label; and the same
again with one random walk and its causal past picked out, the walk down the
middle.

    mojo run -I mojo mojo/draw_tree.mojo [n, default 3]
"""

from std.random import seed
from std.sys import argv

from figures.birth_layout import Figure, colour, HALF, R, SLOT, TOP
from figures.layered import Layout
from figures.render import save
from figures.scene import Scene, INK, BLUE, ORANGE
from unfolding.causal import Causal
from unfolding.lazy import walk_within

comptime WALK = 233
"""The seed of the walk shown: of walks 1, 27, 36 and 233, the longest past."""


def tints(mut f: Figure, mut q: Causal, taken: List[Int]) raises -> List[String]:
    """Orange for what the walk that took `taken` goes along and through, blue
    for the rest of what it needs (its causal past: the minimal enabling, one
    only to G4), grey for all else. `f` must hold every node and edge, merged."""
    var sets = q.enabling(taken, q.makings())
    if len(sets) != 1:
        raise Error("this walk has more than one causal past")
    var out = List[String](length=len(f.items), fill=INK)
    for i in sets[0]:
        if i == 0:
            continue
        ref e = q.events[i]
        var box = f.box(q, i)
        var from_ = f.node(q, q.parent[e.graph] if e.jump else e.graph, e.tail)
        for item in [box, from_, f.node(q, e.graph, e.head)]:
            out[item] = BLUE
    var graph = 0
    var at = 0
    out[f.node(q, 0, 0)] = ORANGE
    for i in taken:
        ref e = q.events[i]
        at = e.tail if not e.jump and e.graph == graph and e.head == at else e.head
        graph = e.graph
        out[f.box(q, i)] = ORANGE
        out[f.node(q, graph, at)] = ORANGE
    return out^


def straighten(mut f: Figure, q: Causal, taken: List[Int]) raises -> Float64:
    """A layered drawing with the walk down the middle: its boxes and nodes are
    pinned there, side by side where it turns back to a row it has been in.
    Returns the width, with the walk halfway across."""
    var walk: List[Int] = [f.node(q, 0, 0)]
    var graph = 0
    var at = 0
    for i in taken:
        ref e = q.events[i]
        at = e.tail if not e.jump and e.graph == graph and e.head == at else e.head
        graph = e.graph
        walk.append(f.box(q, i))
        walk.append(f.node(q, graph, at))
    var row = List[Int]()
    var half = List[Float64]()
    for i in range(len(f.items)):
        row.append(f.row(i))
        half.append(HALF if f.items[i].event >= 0 else R)
    var edges = f.ends.copy()
    for i in f.birth:
        edges.append(i)
    var layout = Layout(row, half, edges, walk, 16.0, 6.0)
    layout.arrange(40, 40)

    var widest = 0.0
    for x in layout.x:
        widest = max(widest, abs(x))
    var middle = 90.0 + widest
    f.tick = 150.0
    for i in range(len(f.items)):
        f.items[i].x = middle + layout.x[i]
    for chain in layout.chains:
        var bends = List[Float64]()
        for k in range(1, len(chain) - 1):
            bends.append(middle + layout.x[chain[k]])
            bends.append(TOP + f.tick * Float64(layout.row[chain[k]]) / 2)
        f.bends[String(chain[0], " ", chain[len(chain) - 1])] = bends^
    return 2 * middle


def draw(q: Causal, levels: Int, merged: Bool, path: String, taken: List[Int] = List[Int](), tint: List[String] = List[String]()) raises:
    """Nodes to G_levels and every edge q holds. Where q goes no further than
    the nodes, this is the total causal graph, and no lasso is marked."""
    var edges = 0
    for level in q.level:
        edges = max(edges, level)
    var total = edges == levels
    var f = Figure(merged)
    f.build(q, levels, List[Bool](length=len(q.events), fill=True))
    var last = 0
    var boxes = 0
    for item in f.items:
        last = max(last, item.time)
        boxes += Int(item.event >= 0)

    var width = 0.0
    if len(tint):
        width = straighten(f, q, taken)
    elif total:
        f.place_tight(SLOT / 2)
    else:
        var slot = 0
        f.place(0, slot)
    for item in f.items:
        width = max(width, item.x + SLOT + 20)
    var s = Scene()
    var title = String("Nodes to G", levels, " and edges to G", edges, ", every history")
    if total:
        title = String("Total causal graph to G", levels)
    if merged:
        title += ", merged by label"
    if len(tint):
        title = String("A walk (orange) and its causal past (blue), in the total causal graph to G", levels)
    s.text(20, 28, title, 17, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + f.tick * Float64(t)
        s.line(60, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("t = ", t), 12, INK, "start")
    # no walker here, so the total graph has no lasso of its own step to mark
    f.paint(s, q, lassos=not total, tint=tint)
    for n in range(len(taken)):
        var i = f.box(q, taken[n])
        s.text(f.items[i].x + HALF + 4, f.y(i) + 5, String(n + 1), 15, ORANGE, "start", True)

    var foot = TOP + f.tick * Float64(last) + 50
    var x = 20.0
    var keys: List[String] = [INK, BLUE, ORANGE]
    var called: List[String] = ["not needed", "causal past", "the walk"]
    for k in range(len(keys) if len(tint) else edges):
        var color = keys[k] if len(tint) else colour(k + 1)
        var name = called[k] if len(tint) else String("G", k + 1)
        s.line(x, foot, x + 28, foot, color, 2.4)
        s.text(x + 36, foot + 4, name, 13, color, "start")
        x += 150.0 if len(tint) else 90.0
    var notes: List[String] = [
        "Circle: a node (dashed: a lasso). Box: an edge [x][y] of one graph (under it, its root), halfway between the times of x and y.",
        "Colour arrow: from what a step crossed (an edge, or for a stay a node) to the edge it made. It is the edge's parent.",
        "Grey arrows: from x to the box to y, the two ends of an edge or a jump (dashed). Down is time. Jumps into the last graph are left out.",
        "The same labels twice are two different nodes or edges, of different histories.",
    ]
    if merged:
        notes[0] = "Circle: a node label (dashed: a lasso in every history). Box: an edge label [x][y], halfway between the times of x and y."
        notes[3] = "Each arrow is real in some history. Shapes side by side need not exist in the same one."
    if total:
        notes[0] = "Circle: a node label. Box: an edge label [x][y], halfway between the times of x and y."
        notes[2] = "Grey arrows: from x to the box to y, the two ends of an edge or a jump (dashed). Down is time."
        notes[3] = "A box needs every arrow into it, a circle one. Histories are merged here, so not every such choice is a real walk."
    if len(tint):
        notes[1] = "Arrow from box to box: the edge the step walked. Arrows through a box: the edge's two ends."
        notes[2] = "Down is time. Orange number: the step of the walk along that edge; a step back goes up the page."
        notes[3] = "Causal past: the edges and jumps the walk cannot be made without, other than those it takes."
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
    var total = Causal()
    total.every(4)
    draw(total, 4, True, "figures/causal/total-g4.svg")
    seed(WALK)
    var walk = walk_within(4)
    var taken = total.follow(walk)
    var f = Figure(True)
    f.build(total, 4, List[Bool](length=len(total.events), fill=True))
    draw(total, 4, True, "figures/causal/total-walk.svg", taken, tints(f, total, taken))
