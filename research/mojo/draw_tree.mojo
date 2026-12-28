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

from figures.birth_layout import Figure, Item, colour, HALF, SLOT, TOP
from figures.pinned import Pinned
from figures.render import save
from figures.scene import Scene, INK, BLUE, ORANGE
from unfolding.causal import Causal
from unfolding.lazy import walk_within

comptime WALK = 233
"""The seed of the walk shown: of walks 1, 27, 36 and 233, the longest past."""


def shape(mut f: Figure, key: String, item: Item) raises -> Int:
    """The item under `key`, made if it is not there."""
    if key not in f.index:
        f.index[key] = len(f.items)
        f.items.append(item.copy())
    return f.index[key]


def again(
    mut f: Figure, q: Causal, i: Int, step: Int, left: Int, at: Int, start: Int,
    key: String,
) raises -> Tuple[Int, Int]:
    """Event i taken as step `step` of a walk that has gone back in time, from
    the item `start` of node `left` to node `at`: a box and a node of its own,
    at that step, caused by the node left and by the edge gone along. Returns
    them; the same `key` and step give the same two."""
    ref e = q.events[i]
    var made = f.box(q, i)
    var names = q.names(i)
    var box = shape(f, String(key, " ", names[0], names[1], " ", step), Item(i, e.graph, e.head, step))
    var node = shape(f, String(key, " ", q.graphs[e.graph].label(at), " ", step), Item(-1, e.graph, at, step))
    var from_ = start
    var to = node
    if not e.jump:
        if q.forwards(i) != (e.tail == left):
            from_, to = to, from_
        f.link(made, box, True, False)
    f.link(from_, box, False, False)
    f.link(box, to, False, False)
    return (box, node)


def _walks(
    mut f: Figure, q: Causal, moves: Dict[String, List[Int]], graph: Int, at: Int,
    step: Int, item: Int, mut used: List[Int],
) raises:
    """Every way on from node `at`, drawn at `item`, as step `step`."""
    for i in moves.get(String(graph, " ", at), List[Int]()):
        ref e = q.events[i]
        var to = e.head if e.jump or e.tail == at else e.tail
        if not e.jump and to in used:
            continue
        var node: Int
        if q.graphs[e.graph].time(to) == step:
            node = f.node(q, e.graph, to)
        else:
            node = again(f, q, i, step, at, to, item, "every")[1]
        if e.jump:
            var fresh: List[Int] = [to]
            _walks(f, q, moves, e.graph, to, step + 1, node, fresh)
        else:
            used.append(to)
            _walks(f, q, moves, graph, to, step + 1, node, used)
            _ = used.pop()


def unroll_all(mut f: Figure, q: Causal) raises:
    """Puts every walk of the graphs q holds on the total graph, one step a
    level, so that each runs downward: the graph's own shapes while it has only
    gone forward in time, and ones of their own from its first step back."""
    var moves = Dict[String, List[Int]]()  # "graph node" -> events open there
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var ends: List[String] = [String(q.parent[e.graph] if e.jump else e.graph, " ", e.tail)]
        if not e.jump:
            ends.append(String(e.graph, " ", e.head))
        for key in ends:
            if key not in moves:
                moves[key] = List[Int]()
            moves[key].append(i)

    var used: List[Int] = [0]
    _walks(f, q, moves, 0, 0, 1, f.node(q, 0, 0), used)


def unroll(mut f: Figure, q: Causal, taken: List[Int], mut tint: List[String]) raises -> List[Int]:
    """Puts the walk that took `taken` on the total graph, one step a level, and
    returns its items in order. A step stays the graph's own box while the walk
    has only gone down; from its first step back, each step is a new box, caused
    by the node it leaves and the edge it goes along. `tint`: orange for the
    walk, blue for the rest of what it needs (its causal past: the minimal
    enabling, one only to G4), grey for all else."""
    var sets = q.enabling(taken, q.makings())
    if len(sets) != 1:
        raise Error("this walk has more than one causal past")
    tint = List[String](length=len(f.items), fill=INK)
    for i in sets[0]:
        if i == 0:
            continue
        ref e = q.events[i]
        var from_ = f.node(q, q.parent[e.graph] if e.jump else e.graph, e.tail)
        for item in [f.box(q, i), from_, f.node(q, e.graph, e.head)]:
            tint[item] = BLUE
    var graph = 0
    var at = 0
    var walk: List[Int] = [f.node(q, 0, 0)]
    tint[walk[0]] = ORANGE
    var down = True
    for n in range(len(taken)):
        var i = taken[n]
        ref e = q.events[i]
        var left = at
        at = e.tail if not e.jump and e.graph == graph and e.head == at else e.head
        graph = e.graph
        var box = f.box(q, i)
        var node = f.node(q, graph, at)
        down = down and q.graphs[graph].time(at) == n + 1
        if not down:
            box, node = again(f, q, i, n + 1, left, at, walk[len(walk) - 1], "walk")
            while len(tint) < len(f.items):
                tint.append(ORANGE)
        tint[box] = ORANGE
        tint[node] = ORANGE
        walk.append(box)
        walk.append(node)
    return walk^


def straighten(mut f: Figure, walk: List[Int], tint: List[String]) raises -> Float64:
    """The walk in a straight column, the rest placed for readable arrows.
    Returns the width, with the walk halfway across."""
    f.tick = 150.0
    var y = List[Float64]()
    for i in range(len(f.items)):
        y.append(f.y(i))
    var edges = f.ends.copy()
    for i in f.birth:
        edges.append(i)
    var weight = List[Float64]()
    for k in range(len(edges) // 2):
        var shown = tint[edges[2 * k]] != INK and tint[edges[2 * k + 1]] != INK
        weight.append(3.0 if shown else 1.0)
    var layout = Pinned(y, edges, weight, walk)
    layout.arrange(1500000)

    var widest = 0.0
    for x in layout.x:
        widest = max(widest, abs(x))
    var middle = 90.0 + widest
    for i in range(len(f.items)):
        f.items[i].x = middle + layout.x[i]

    # an arrow that would run along the walk goes beside it, left and right
    # in turn
    var side = 46.0
    for k in range(len(f.birth) // 2):
        var a = f.birth[2 * k]
        var b = f.birth[2 * k + 1]
        if a in walk and b in walk:
            f.beside[String(a, " ", b)] = side
            side = -side
    return 2 * middle


def check_downward(f: Figure) raises:
    """Raises unless each colour arrow runs down the page and each box has an
    end above it: no cause below its effect."""
    for k in range(len(f.birth) // 2):
        if f.y(f.birth[2 * k]) >= f.y(f.birth[2 * k + 1]):
            raise Error("a cause is drawn below its effect")
    var caused = List[Bool](length=len(f.items), fill=False)
    for k in range(len(f.ends) // 2):
        var a = f.ends[2 * k]
        var b = f.ends[2 * k + 1]
        caused[b if f.y(a) < f.y(b) else a] = True
    for i in range(len(f.items)):
        if f.items[i].event >= 0 and not caused[i]:
            raise Error("a step is drawn above both ends of its edge")


def draw(q: Causal, levels: Int, merged: Bool, path: String, taken: List[Int] = List[Int]()) raises:
    """Nodes to G_levels and every edge q holds. Where q goes no further than
    the nodes, this is the total causal graph, and no lasso is marked."""
    var edges = 0
    for level in q.level:
        edges = max(edges, level)
    var total = edges == levels
    var f = Figure(merged)
    f.build(q, levels, List[Bool](length=len(q.events), fill=True))
    var tint = List[String]()
    var walk = List[Int]()
    if len(taken):
        walk = unroll(f, q, taken, tint)
    if total and not len(taken):
        unroll_all(f, q)
    if total:
        check_downward(f)
    var last = 0
    var boxes = 0
    for item in f.items:
        last = max(last, item.time)
        boxes += Int(item.event >= 0)

    var width = 0.0
    if len(tint):
        width = straighten(f, walk, tint)
    elif total:
        f.place_colex(q, levels)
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
    if total:
        title += " and step"
    if len(taken):
        title = String("A walk (orange) and its causal past (blue), in the total causal graph to G", levels)
    s.text(20, 28, title, 17, INK, "start", True)
    for t in range(last + 1):
        var at = TOP + f.tick * Float64(t)
        s.line(60, at, width - 20, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("step " if total and not len(taken) else "t = ", t), 12, INK, "start")
    # no walker here, so the total graph has no lasso of its own step to mark
    f.paint(s, q, lassos=not total, tint=tint)
    for n in range(len(taken)):
        var i = walk[2 * n + 1]
        s.text(f.items[i].x + HALF + 4, f.y(i) - HALF + 8, String(n + 1), 15, ORANGE, "start", True)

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
    if total and not len(tint):
        notes[0] = "Circle: a node label. Box: a step along the edge [x][y]. Every walk runs downward, one row a step."
        notes[1] = "Colour arrow: from what was crossed to make the edge, or, for a step again after going back in time, from the edge it goes along."
        notes[2] = "Grey arrows join a box to its two ends, pointing in birth direction. Read causes downward, whichever way a head points."
        notes[3] = "Columns as in the total unfolding, in colex order. Histories are merged, so not every downward path is a walk."
    if len(tint):
        notes[0] = "Circle: a node label. Box: an edge label [x][y], halfway between the times of x and y."
        notes[1] = "Arrow from box to box: the edge the step walked. Arrows through a box: the edge's two ends, in birth direction, so some point up."
        notes[2] = "Cause is above effect. The walk takes one level a step: after it first steps back, its steps are shapes of their own."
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
    draw(total, 4, True, "figures/causal/total-walk.svg", total.follow(walk_within(4)))
