"""Draws the graphs of a history: layout and style put together.

`Style` says what is shown. The graphs come from `history.mojo`, the positions
from `layout.mojo`, and the result is a Scene that `render.save` writes out.
"""

from figures.scene import Scene, INK, ORANGE, BLUE, PURPLE, GREEN
from figures.history import Step
from figures.layout import Positions, columns, lex_order, span_order, spring
from figures.labels import Labeller

comptime WIDEST_ROW = 1500.0
comptime NAMED_UP_TO = 64
"""Graphs larger than this have no node names unless asked."""


struct Style(Copyable, Movable):
    var order: String
    """colex, lex, span or spring."""
    var colour: String
    """copy, birth or none."""
    var labels: String
    """Edge labels: none, birth (the node that made the edge) or signature."""
    var names: String
    """Node names: auto, on or off."""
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
        self.dead = False
        self.arrows = True
        self.first = 1
        self.next_root = ""


@fieldwise_init
struct Picture(Movable):
    var scene: Scene
    var width: Int
    var height: Int


def display_name(g: Step, v: Int) -> String:
    """The depth word; with dots once a depth has two digits."""
    if g.height() <= 10:
        return g.names[v]
    var out = String("")
    for i in range(len(g.words[v])):
        if i > 0:
            out += "."
        out += String(g.words[v][i])
    return out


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
        var k = g.common(e)
        for i in range(k):
            if i > 0 and g.height() > 10:
                out += "."
            out += String(g.words[a][i])
    return out


def _place(g: Step, style: Style, dx: Float64, dy: Float64) -> Positions:
    if style.order == "spring":
        return spring(g, dx * 1.2, dx - 4)
    var rank = List[Int]()
    if style.order == "lex":
        rank = lex_order(g)
    elif style.order == "span":
        rank = span_order(g)
    else:
        for c in range(g.width()):
            rank.append(c)
    return columns(g, rank, dx, dy)


def draw_history(h: List[Step], roots: List[String], style: Style) raises -> Picture:
    """h[k] is G(k+1) and roots[k] the root that unfolds it."""
    if style.first < 1 or style.first > len(h):
        raise Error("there is no G" + String(style.first) + " to start from")
    var s = Scene()
    var spread = style.order == "spring"
    var left = 24.0
    var x = left
    var top = 20.0
    var row_bottom = 0.0
    var right = 0.0
    var any_copy = False
    var any_root = False
    var any_dead = False
    var born_to = 1

    for k in range(style.first - 1, len(h)):
        ref g = h[k]
        var named = style.names == "on" or (style.names == "auto" and g.size() <= NAMED_UP_TO)
        var letters = 0
        if named:
            for v in range(g.size()):
                letters = max(letters, display_name(g, v).byte_length())
        var r = max(12.0, 3.6 * Float64(letters) + 4) if named else (9.0 if spread else 5.0)
        var dx = 2 * r + (14.0 if named else 12.0)
        var dy = 2 * r + 40
        if style.labels != "none":
            dx += 26 + 6 * Float64(k)
            dy += 36
        var p = _place(g, style, dx, dy)

        var title = "G" + String(k + 1) + ": " + String(g.size()) + " node" + ("s" if g.size() != 1 else "")
        title += ", " + String(len(g.tail)) + " edge" + ("s" if len(g.tail) != 1 else "")
        var title_width = 7.2 * Float64(title.byte_length())
        var wide = max(p.width + 2 * r, title_width)
        if x > left and x + wide > WIDEST_ROW:
            x = left
            top = row_bottom + 44
        var ox = x + wide / 2 - p.width / 2
        var oy = top + 30 + r
        s.text(x + wide / 2, top + 6, title, 14)

        var labels = Labeller()
        for e in range(len(g.tail)):
            var a = g.tail[e]
            var b = g.head[e]
            labels.add(ox + p.x[a], oy + p.y[a], ox + p.x[b], oy + p.y[b])
        for e in range(len(g.tail)):
            var colour = String(INK)
            var width = 1.2
            if style.colour == "copy" and k > 0 and g.is_copy_edge(e):
                colour = ORANGE
                width = 2.2
                any_copy = True
            elif style.colour == "birth":
                var born = g.common(e) + 1
                colour = born_colour(born)
                width = 1.8
                born_to = max(born_to, born)
            var arrow = (9.0 if named else 7.0) if style.arrows else 0.0
            if style.labels == "none":
                s.edge(labels.x1[e], labels.y1[e], labels.x2[e], labels.y2[e], r, colour, width, arrow)
            else:
                labels.draw(s, e, edge_label(g, e, style.labels), r, colour, width, arrow)

        var next_root = roots[k] if k < len(roots) else style.next_root
        var found = next_root == ""
        for v in range(g.size()):
            var vx = ox + p.x[v]
            var vy = oy + p.y[v]
            var dead = style.dead and not g.alive[v]
            any_dead = any_dead or dead
            var is_root = g.names[v] == next_root
            found = found or is_root
            any_root = any_root or is_root
            var colour = String(PURPLE) if dead else String(INK)
            s.circle(vx, vy, r, colour, 3.5 if is_root else (1.6 if dead else 1.2), "4 3" if dead else "")
            if named:
                s.text(vx, vy + 4, display_name(g, v), 12)
            elif spread:
                s.text(vx, vy + 4, String(g.depth[v]), 12)
        if not found:
            raise Error("no node " + next_root + " in G" + String(k + 1))

        row_bottom = max(row_bottom, oy + p.height + r)
        right = max(right, x + wide)
        x += wide + 56

    # Legend and the notes a reader needs.
    var notes = List[String]()
    if style.order == "colex":
        notes.append("columns: vertices of the previous graph, colex order; depth runs down")
    elif style.order == "lex":
        notes.append("columns: vertices of the previous graph, lex order; depth runs down")
    elif style.order == "span":
        notes.append("columns: vertices of the previous graph, reordered to shorten edges (not canonical)")
    else:
        notes.append("spring layout, not canonical; the last letter of a name (or the number) is the depth")
    if style.arrows:
        notes.append("arrows: birth arrows, along which the first coordinate that differs increases")
    if style.labels == "birth":
        notes.append("edge labels: the node that made the edge by staying")
    elif style.labels == "signature":
        notes.append("edge labels: how each later coordinate changes along the edge")

    var y = row_bottom + 34
    var lx = left
    if any_copy:
        s.line(lx, y - 4, lx + 26, y - 4, ORANGE, 2.2)
        s.text(lx + 34, y, "copy of the previous graph", 13, INK, "start")
        lx += 230
    for born in range(2, born_to + 1):
        s.line(lx, y - 4, lx + 26, y - 4, born_colour(born), 2.2)
        s.text(lx + 34, y, "born in G" + String(born), 13, INK, "start")
        lx += 130
    if any_root:
        s.circle(lx + 8, y - 4, 8, INK, 3.5)
        s.text(lx + 22, y, "next root", 13, INK, "start")
        lx += 110
    if any_dead:
        s.circle(lx + 8, y - 4, 8, PURPLE, 1.6, "4 3")
        s.text(lx + 22, y, "dead: only lassos end here", 13, INK, "start")
        lx += 210
    right = max(right, lx)
    if lx > left:
        y += 24
    for note in notes:
        s.text(left, y, note, 13, INK, "start")
        right = max(right, left + 6.4 * Float64(note.byte_length()))
        y += 19
    return Picture(s^, Int(right) + 24, Int(y))
