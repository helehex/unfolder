"""Draws the graphs of a history: layout and style put together.

`Style` says what is shown. The graphs come from `unfolding/history.mojo`, the positions
from `layout.mojo`, and the result is a Scene that `render.save` writes out.
"""

from figures.scene import Scene, NODE, INK, ORANGE, BLUE, PURPLE, GREEN
from unfolding.history import Step
from figures.layout import Positions, columns, lex_order, span_order, spring, max_span, row_height
from figures.labels import Labeller

comptime WIDEST_ROW = 1100.0
"""Wider pictures are scaled down when shown, and their text with them."""
comptime NAMED_UP_TO = 80
comptime BESIDE = 5.0
"""The radius of a node with its list of times beside it."""
comptime LONGEST_NAME = 6
"""Past either, the nodes of a picture shrink to dots named by column and depth."""


struct Style(Copyable, Movable):
    var order: String
    """colex, lex, span or spring."""
    var colour: String
    """copy, birth or none."""
    var labels: String
    """Edge labels: none, birth (the node that made the edge) or signature."""
    var words: Bool
    """Name nodes by depth words, not by the lists of times of the total
    unfolding."""
    var names: String
    """Names inside the nodes: auto, on or off."""
    var size: String
    """Nodes: named (every node the same size), small (dots) or auto."""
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
        self.words = False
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


def display_name(g: Step, v: Int, words: Bool) -> String:
    """The list of times; or the depth word, with dots once a depth has two
    digits."""
    if not words:
        return g.label(v)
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


def edge_label(g: Step, e: Int, kind: String, words: Bool = True) -> String:
    var a = g.tail[e]
    var b = g.head[e]
    var out = String("")
    if kind == "signature":
        for i in range(1, len(g.words[a])):
            var d = g.words[b][i] - g.words[a][i]
            out += "0" if d == 0 else ("+" if d > 0 else "−")
    else:
        var k = g.common(e)
        if not words:
            # The birth node: the times the two ends share.
            out = "["
            for i in range(k - 1):
                out += (", " if i > 0 else "") + String(g.times[a][i])
            return out + "]"
        for i in range(k):
            if i > 0 and g.height() > 10:
                out += "."
            out += String(g.words[a][i])
    return out


def column_name(g: Step, v: Int, words: Bool) -> String:
    """The vertex of the previous graph that v lies over."""
    var out = String("")
    if not words:
        out = "["
        for i in range(len(g.times[v]) - 1):
            out += (", " if i > 0 else "") + String(g.times[v][i])
        return out + "]"
    for i in range(len(g.words[v]) - 1):
        if i > 0 and g.height() > 10:
            out += "."
        out += String(g.words[v][i])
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
    var any_headed = False

    # One node size for the whole picture.
    # A list of times is too long for a node: it is set beside a small one.
    var listed = not style.words
    var fits = True
    for k in range(style.first - 1, len(h)):
        fits = fits and h[k].size() <= NAMED_UP_TO
        for v in range(h[k].size()):
            fits = fits and (listed or display_name(h[k], v, True).byte_length() <= LONGEST_NAME)
    var small = style.size == "small" or (style.size == "auto" and not fits)
    var named = style.names == "on" or (style.names == "auto" and not small)

    for k in range(style.first - 1, len(h)):
        ref g = h[k]
        var letters = 0
        for v in range(g.size()):
            letters = max(letters, display_name(g, v, style.words).byte_length())
        var r: Float64
        var dx: Float64
        var dy: Float64
        if named and listed:
            r = BESIDE
            dx = max(56.0, 5.0 * Float64(letters) + 24)
            dy = 72.0
        elif named:
            r = NODE
            dx = 2 * r + 30
            dy = 2 * r + 44
        else:
            r = NODE if spread else 4.0
            # Room for the column headings, which are one letter shorter.
            dx = max(34.0, 7.0 * Float64(letters - 1) + 12)
            dy = 56.0
        if style.labels != "none":
            dx += 26 + 6 * Float64(k)
            dy += 36
        dx *= style.scale
        dy *= style.scale

        var headed = small and not named and not spread and k > 0
        var p: Positions
        if spread:
            p = spring(g, dx * 1.2, max(dx - 4, 3 * r))
        else:
            var rank = ranks(g, style.order)
            dy = max(dy, row_height(max_span(g, rank), dx, r + 3))
            p = columns(g, rank, dx, dy)
        any_headed = any_headed or headed

        var title = "G" + String(k + 1) + ": " + String(g.size()) + " node" + ("s" if g.size() != 1 else "")
        title += ", " + String(len(g.tail)) + " edge" + ("s" if len(g.tail) != 1 else "")
        var title_width = 7.2 * Float64(title.byte_length())
        var margin = 26.0 if headed else 0.0
        var wide = max(p.width + 2 * r + 2 * margin + (dx if headed else 0.0), title_width)
        # Room for the list beside the rightmost node.
        var beside = 5.0 * Float64(letters) if named and listed else 0.0
        wide = max(wide, p.width + 2 * r + 2 * beside)
        if x > left and x + wide > WIDEST_ROW:
            x = left
            top = row_bottom + 44
        var ox = x + wide / 2 - p.width / 2
        var oy = top + 30 + r
        s.text(x + wide / 2, top + 6, title, 14)
        if headed:
            oy += 22
            var done = List[Bool](length=g.width(), fill=False)
            for v in range(g.size()):
                if not done[g.column[v]]:
                    done[g.column[v]] = True
                    s.text(ox + p.x[v], oy - 22, column_name(g, v, style.words), 12)
            for d in range(g.height()):
                # Every node of a graph is the same number of ticks after its depth.
                var row = d if style.words else g.time(0) - g.depth[0] + d
                s.text(ox - 22, oy + dy * Float64(d) + 4, String(row), 12, INK, "end")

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
            var arrow = (8.0 if named else 6.0) if style.arrows else 0.0
            if style.labels == "none":
                s.edge(labels.x1[e], labels.y1[e], labels.x2[e], labels.y2[e], r, colour, width, arrow)
            else:
                labels.draw(s, e, edge_label(g, e, style.labels, style.words), r, colour, width, arrow)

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
            # A root has a thicker outline; no second circle goes round a node.
            s.circle(vx, vy, r, INK, 3.0 if is_root else 1.2, "", dead)
            if named and listed:
                s.text(vx + r + 2, vy - r, display_name(g, v, False), 9, INK, "start")
            elif named:
                s.label(vx, vy, display_name(g, v, True), r)
            elif spread:
                # No columns to read the depth from.
                s.label(vx, vy, String(g.depth[v] if style.words else g.time(v)), r)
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
        notes.append("spring layout, not canonical; the last entry of a name (or the number) is its " + ("depth" if style.words else "time"))
    if any_headed:
        notes.append("small nodes: a node's name is its column heading followed by its " + ("depth" if style.words else "time") + " (left)")
    if style.arrows:
        notes.append("arrows: birth arrows, along which the first entry that differs increases")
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
        s.dead_key(lx, y)
        lx += 210
    right = max(right, lx)
    if lx > left:
        y += 24
    for note in notes:
        s.text(left, y, note, 13, INK, "start")
        right = max(right, left + 6.4 * Float64(note.byte_length()))
        y += 19
    return Picture(s^, Int(right) + 24, Int(y))
