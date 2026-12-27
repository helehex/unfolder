"""Draws the graphs of a history: layout and style put together.

`Style` says what is shown. The graphs come from `history.mojo`, the positions
from `layout.mojo`, and the result is a Scene that `render.save` writes out.
"""

from figures.scene import SMALL, Scene, NODE, INK, ORANGE, BLUE, PURPLE, GREEN
from figures.history import Step
from figures.layout import Positions, columns, lex_order, span_order, spring, max_span, row_height
from figures.labels import Labeller

comptime NAMED_UP_TO = 80


struct Style(Copyable, Movable):
    var order: String
    """colex, lex, span or spring."""
    var colour: String
    """copy, birth or none."""
    var labels: String
    """Edge labels: none, birth (the node that made the edge) or signature."""
    var names: String
    """Node names: auto, on or off."""
    var size: String
    """named puts names inside larger nodes; auto and small set them beside."""
    var scale: Float64
    """Stretches the spacing."""
    var dead: Bool
    var arrows: Bool
    var first: Int
    """Draw from G<first> on."""
    var next_root: String
    """The next root of the last graph, if it is to be outlined."""

    def __init__(out self):
        self.order = "colex"
        self.colour = "copy"
        self.labels = "none"
        self.names = "auto"
        self.size = "auto"
        self.scale = 1.0
        self.dead = True
        self.arrows = True
        self.first = 1
        self.next_root = ""


@fieldwise_init
struct Picture(Movable):
    var scene: Scene
    var width: Int
    var height: Int


def display_name(g: Step, v: Int) -> String:
    """The node's list of times."""
    return g.label(v)


def born_colour(born: Int) -> String:
    """The colour of an edge born in G<born>, born >= 2."""
    var colours = [String(BLUE), GREEN, PURPLE, ORANGE, INK]
    return colours[(born - 2) % 5]


def edge_label(g: Step, e: Int, kind: String) -> String:
    var a = g.tail[e]
    var b = g.head[e]
    var out = String("")
    if kind == "signature":
        for i in range(1, len(g.words[a])):
            var d = g.words[b][i] - g.words[a][i]
            out += "0" if d == 0 else ("+" if d > 0 else "−")
    else:
        # The birth node: the times the two ends share.
        out = "["
        for i in range(g.common(e) - 1):
            out += (", " if i > 0 else "") + String(g.times[a][i])
        out += "]"
    return out


def ranks(g: Step, order: String) -> List[Int]:
    """rank[c]: the place of column c."""
    if order == "lex":
        return lex_order(g)
    if order == "span":
        return span_order(g)
    var rank = List[Int]()
    for c in range(g.width()):
        rank.append(c)
    return rank^


def _edges(
    mut s: Scene, g: Step, p: Positions, ox: Float64, oy: Float64, k: Int,
    r: Float64, style: Style, mut any_copy: Bool, mut born_to: Int,
) raises:
    var labels = Labeller()
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        labels.add(ox + p.x[a], oy + p.y[a], ox + p.x[b], oy + p.y[b])
    for e in range(len(g.tail)):
        var colour = String(INK)
        var width = 0.9
        if style.colour == "copy" and k > 0 and g.is_copy_edge(e):
            colour = ORANGE
            width = 1.6
            any_copy = True
        elif style.colour == "birth":
            var born = g.common(e) + 1
            colour = born_colour(born)
            width = 1.4
            born_to = max(born_to, born)
        var arrow = 6.0 if style.arrows else 0.0
        if style.labels == "none":
            s.edge(labels.x1[e], labels.y1[e], labels.x2[e], labels.y2[e], r, colour, width, arrow)
        else:
            labels.draw(s, e, edge_label(g, e, style.labels), r, colour, width, arrow, 9)


def _title(mut s: Scene, g: Step, k: Int, x: Float64, top: Float64):
    s.text(x, top, "G" + String(k + 1), 14)
    var size = String(g.size()) + " node" + ("s" if g.size() != 1 else "")
    size += ", " + String(len(g.tail)) + " edge" + ("s" if len(g.tail) != 1 else "")
    s.text(x, top + 16, size, 10)


def draw_history(h: List[Step], roots: List[String], style: Style) raises -> Picture:
    """h[k] is G(k+1) and roots[k] the root that unfolds it.

    Laid out as the figures of the total unfolding are: one time axis, the same
    column and row spacing in every panel, small nodes with their names beside
    them, and the next root marked by a thicker outline.
    """
    if style.first < 1 or style.first > len(h):
        raise Error("there is no G" + String(style.first) + " to start from")
    var s = Scene()
    var spread = style.order == "spring"
    var first = style.first - 1
    var any_copy = False
    var any_root = False
    var any_dead = False
    var born_to = 1

    var named = style.names != "off"
    var inside = style.size == "named"
    for k in range(first, len(h)):
        if style.names == "auto" and h[k].size() > NAMED_UP_TO:
            named = False
    var r = NODE if inside else SMALL

    # One spacing for every panel.
    var dx = 72.0 if style.labels == "none" else 110.0
    var dy = 90.0 if style.labels == "none" else 120.0
    var ranking = List[List[Int]]()
    var low = 0
    var high = 0
    for k in range(first, len(h)):
        ref g = h[k]
        ranking.append(ranks(g, style.order if not spread else "colex"))
        dy = max(dy, row_height(max_span(g, ranking[k - first]), dx, r + 3))
        var start = g.time(0) - g.depth[0]
        low = start if k == first else min(low, start)
        high = max(high, start + g.height() - 1)
    dx *= style.scale
    dy *= style.scale

    var top = 24.0
    var rows = top + 48
    var x = 70.0
    var bottom = rows
    for k in range(first, len(h)):
        ref g = h[k]
        var p: Positions
        var oy = rows
        if spread:
            p = spring(g, dx * 1.2, dx)
        else:
            p = columns(g, ranking[k - first], dx, dy)
            # A node at depth 0 sits on the row of its time.
            oy = rows + dy * Float64(g.time(0) - g.depth[0] - low)
        var wide = max(p.width + 60, 120.0)
        var ox = x + wide / 2 - p.width / 2 - 20
        _title(s, g, k, ox + p.width / 2, top)
        _edges(s, g, p, ox, oy, k, r, style, any_copy, born_to)

        var next_root = roots[k] if k < len(roots) else style.next_root
        var found = next_root == ""
        for v in range(g.size()):
            var vx = ox + p.x[v]
            var vy = oy + p.y[v]
            var dead = style.dead and not g.alive[v]
            any_dead = any_dead or dead
            var is_root = next_root != "" and g.named(v, next_root)
            found = found or is_root
            any_root = any_root or is_root
            s.circle(vx, vy, r, INK, 2.8 if is_root else 1.2, "", dead)
            if named and inside:
                s.label(vx, vy, display_name(g, v), r)
            elif named:
                s.name(vx, vy, display_name(g, v))
        if not found:
            raise Error("no node " + next_root + " in G" + String(k + 1))
        bottom = max(bottom, oy + p.height)
        x += wide + 30

    var right = x
    if not spread:
        for t in range(low, high + 1):
            var y = rows + dy * Float64(t - low)
            s.line(56, y, right, y, INK, 0.4, "1 5", 0.35)
            s.text(16, y + 4, "t = " + String(t), 11, INK, "start")

    # Legend and the notes a reader needs.
    var notes = List[String]()
    if style.order == "colex":
        notes.append("Down is time. Columns are the vertices of the previous graph, in colex order.")
    elif style.order == "lex":
        notes.append("Down is time. Columns are the vertices of the previous graph, in lex order.")
    elif style.order == "span":
        notes.append("Down is time. Columns are reordered to shorten edges (not canonical).")
    else:
        notes.append("Spring layout, not canonical.")
    if style.arrows:
        notes.append("Arrows point at birth: the first entry that differs increases.")
    if style.labels == "birth":
        notes.append("Edge labels: the node that made the edge by staying.")
    elif style.labels == "signature":
        notes.append("Edge labels: how each entry changes along the edge.")

    var y = bottom + 46
    var lx = 20.0
    if any_copy:
        s.line(lx, y - 4, lx + 26, y - 4, ORANGE, 1.6)
        s.text(lx + 34, y, "copy of the previous graph", 12, INK, "start")
        lx += 220
    for born in range(2, born_to + 1):
        s.line(lx, y - 4, lx + 26, y - 4, born_colour(born), 1.6)
        s.text(lx + 34, y, "born in G" + String(born), 12, INK, "start")
        lx += 130
    if any_root:
        s.circle(lx + 8, y - 4, r, INK, 2.8)
        s.text(lx + 20, y, "next root", 12, INK, "start")
        lx += 100
    if any_dead:
        s.dead_key(lx, y)
        lx += 210
    right = max(right, lx)
    if lx > 20:
        y += 22
    for note in notes:
        s.text(20, y, note, 12, INK, "start")
        right = max(right, 20 + 6.0 * Float64(note.byte_length()))
        y += 18
    return Picture(s^, Int(right) + 24, Int(y))
