"""The figure of docs/literature.md: one tree of walks, two cut-off rules.

Run from research/: mojo run -I mojo mojo/draw_cutoffs.mojo

The graph is the square with stays. Both trees are generated here, and the
node counts written in the note are checked.
"""

from figures.scene import Scene, INK, ORANGE
from figures.render import save

comptime R = 8.0
comptime DX = 22.0
comptime DY = 58.0


@fieldwise_init
struct Node(Copyable, Movable):
    var vertex: Int
    var depth: Int
    var parent: Int
    var expanded: Bool


def moves(v: Int) -> List[Int]:
    """The closed neighbourhood on the square 0-1-2-3."""
    return [v, (v + 1) % 4, (v + 3) % 4]


def on_branch(t: List[Node], i: Int, v: Int) -> Bool:
    var j = i
    while j >= 0:
        if t[j].vertex == v:
            return True
        j = t[j].parent
    return False


def tree(local: Bool) -> List[Node]:
    """Breadth first. A node is a leaf if its vertex was met on its own branch
    (local), or was already expanded anywhere (global)."""
    var t: List[Node] = [Node(0, 0, -1, True)]
    var done: List[Bool] = [True, False, False, False]
    var i = 0
    while i < len(t):
        if t[i].expanded:
            for w in moves(t[i].vertex):
                var more = not (on_branch(t, i, w) if local else done[w])
                if more:
                    done[w] = True
                t.append(Node(w, t[i].depth + 1, i, more))
        i += 1
    return t^


def place(t: List[Node], i: Int, mut x: List[Float64], mut next: Float64):
    """Leaves take the next free column, a parent sits over its children."""
    var first = -1.0
    var last = -1.0
    for j in range(len(t)):
        if t[j].parent == i:
            place(t, j, x, next)
            if first < 0:
                first = x[j]
            last = x[j]
    if first < 0:
        x[i] = next
        next += DX
    else:
        x[i] = (first + last) / 2


def draw(mut s: Scene, t: List[Node], left: Float64) -> Float64:
    var x = List[Float64](length=len(t), fill=0.0)
    var next = left + R + 2
    place(t, 0, x, next)
    for i in range(len(t)):
        var y = 50.0 + DY * Float64(t[i].depth)
        var p = t[i].parent
        if p >= 0:
            s.edge(x[p], 50.0 + DY * Float64(t[p].depth), x[i], y, R, INK, 1.0, 5.0)
        s.circle(x[i], y, R, INK if t[i].expanded else ORANGE, 1.2, "", not t[i].expanded)
        s.label(x[i], y, String(t[i].vertex), R)
    return next


def main() raises:
    var a = tree(True)
    var b = tree(False)
    if len(a) != 22 or len(b) != 13:
        raise Error("node counts are not as the note says")
    var s = Scene()
    var mid = draw(s, a, 0.0)
    var right = draw(s, b, mid + 40)
    s.text(mid / 2, 20, "cut on the own branch: 22 nodes", 13)
    s.text((mid + 40 + right) / 2, 20, "cut anywhere: 13 nodes", 13)
    s.text(right / 2, 50 + 4 * DY + 36, "dashed: the walk is not extended", 12, ORANGE)
    var width = Int(right) + 10
    var height = 4 * 58 + 100
    save(s, "figures/connections/cutoffs.svg", width, height)
