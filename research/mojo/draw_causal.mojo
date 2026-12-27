"""The figures of docs/causal.md.

Run from research/: mojo run -I mojo mojo/draw_causal.mojo
"""

from figures.scene import SMALL, Scene, INK, ORANGE, BLUE, PURPLE
from figures.render import save
from figures.history import Step, history, next_step


def f(x: Int) -> Float64:
    return Float64(x)


def origin_history(n: Int) raises -> List[Step]:
    var out = List[Step]()
    out.append(Step())
    for k in range(1, n):
        out.append(next_step(out[k - 1], 0))
    return out^


def text_of(w: List[Int]) -> String:
    var s = String()
    for x in w:
        s += String(x)
    return s^


# ------------------------------------------------------------- causal time


def has_word(h: List[Step], w: List[Int]) -> Bool:
    for x in h[len(w) - 1].words:
        if text_of(x) == text_of(w):
            return True
    return False


def times_of(w: List[Int]) -> String:
    """The list of times of a depth word of the origin history, where the root of
    step i is reached at tick i - 1."""
    var out = String("[")
    for i in range(1, len(w)):
        out += (", " if i > 1 else "") + String(i + w[i])
    return out + "]"


def grow_tree(
    mut s: Scene, h: List[Step], w: List[Int], t: Int, last: Int,
    left: Float64, width: Float64, top: Float64,
):
    """The tree of compositions below the word w, at time t. A child either
    raises the last letter (time + 1) or is the next generation; drawn as the
    binary tree of those two moves, so a node at time t stands for one
    composition of t."""
    var x = left + width / 2
    var y = top + 66 * f(t)
    if t == last:
        return
    # The next word in time: start a new generation with gap 1, 2, ...
    var at = left
    var gap = 1
    while t + gap <= last:
        # Subtree widths halve with the gap: 2^(last - t - gap) leaves.
        var share = width / f(1 << gap)
        if t + gap == last:
            share = width / f(1 << (gap - 1))
        var child = w.copy()
        child.append(w[len(w) - 1] + gap - 1)
        var cx = at + share / 2
        var cy = top + 66 * f(t + gap)
        var real = has_word(h, child)
        var colour = ORANGE if gap == 1 else (INK if gap == 2 else BLUE)
        var dash = "" if real else "3 3"
        var faint = 1.0 if real else 0.45
        if gap < 3:
            s.edge(x, y, cx, cy, SMALL, colour, 1.4, 0.0, dash, faint)
        else:
            # Arched, so that it clears the nodes of the smaller gaps.
            s.path(
                String("M ", x + SMALL, " ", y, " Q ", cx, " ", y + 6, " ", cx, " ", cy - SMALL),
                colour, 1.4, dash, faint,
            )
        s.circle(cx, cy, SMALL, INK, 1.2, "" if real else "3 3")
        s.name(cx, cy, times_of(child))
        if real:
            grow_tree(s, h, child, t + gap, last, at, share, top)
        at += share
        gap += 1


def causal_tree() raises:
    var h = origin_history(6)
    var last = 5
    var s = Scene()
    var left = 70.0
    var width = 16 * 72.0
    var top = 62.0
    s.text(16, 24, "Causal time t: each node of each graph, under the vertex it projects to", 13, INK, "start")
    for t in range(last + 1):
        var y = top + 66 * f(t)
        s.line(58, y, left + width + 8, y, INK, 0.6, "1 5", 0.45)
        s.text(16, y + 4, "t = " + String(t), 13, INK, "start")
    var root: List[Int] = [0]
    s.circle(left + width / 2, top, SMALL)
    s.name(left + width / 2, top, "[]")
    grow_tree(s, h, root, 0, last, left, width, top)
    var y = top + 66 * f(last) + 44
    s.line(16, y - 4, 40, y - 4, ORANGE, 1.6)
    s.text(46, y, "gap 1 (copy)", 13, INK, "start")
    s.line(150, y - 4, 174, y - 4, INK, 1.6)
    s.text(180, y, "gap 2 (stay)", 13, INK, "start")
    s.line(284, y - 4, 308, y - 4, BLUE, 1.6)
    s.text(314, y, "gap 3 or more", 13, INK, "start")
    s.line(430, y - 4, 454, y - 4, INK, 1.4, "3 3", 0.45)
    s.text(460, y, "composition that is no node", 13, INK, "start")
    save(s, "figures/causal/tree.svg", Int(left + width) + 24, Int(y) + 16)


# ----------------------------------------------------- depth and birth height


def heights(g: Step) -> List[Int]:
    """The number of odd steps along each word (origin history)."""
    var out = List[Int]()
    for w in g.words:
        var n = 0
        for i in range(1, len(w)):
            if (w[i] - w[i - 1]) % 2 == 1:
                n += 1
        out.append(n)
    return out^


def diagonal() raises:
    var hist = origin_history(5)
    var s = Scene()

    # G4, node by node.
    var g = hist[3].copy()
    var h = heights(g)
    var dx = 178.0
    var dy = 104.0
    var x = List[Float64]()
    var y = List[Float64]()
    for v in range(g.size()):
        var same = 0
        var before = 0
        for u in range(g.size()):
            if g.depth[u] == g.depth[v] and h[u] == h[v]:
                same += 1
                if u < v:
                    before += 1
        x.append(92 + dx * f(h[v]) + 52 * (f(before) - f(same - 1) / 2))
        y.append(96 + dy * f(g.depth[v]) + 0.0)
    s.text(16, 24, "G4: birth arrows go right, depth goes down", 13, INK, "start")
    for k in range(4):
        s.text(92 + dx * f(k), 56, "h = " + String(k), 12)
        s.text(14, 100 + dy * f(k), "d = " + String(k), 12, INK, "start")
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        s.edge(x[a], y[a], x[b], y[b], SMALL, INK if g.depth[b] > g.depth[a] else PURPLE, 1.3, 7.0)
    for v in range(g.size()):
        s.circle(x[v], y[v], SMALL, INK, 1.2, "", not g.alive[v])
        s.name(x[v], y[v], g.label(v))

    # G5, folded onto the lattice.
    var big = hist[4].copy()
    var bh = heights(big)
    var x0 = 766.0
    var ux = 74.0
    var uy = 52.0
    s.text(x0 - 40, 24, "G5 folded: the number of nodes at each (h, d)", 13, INK, "start")
    for k in range(5):
        s.text(x0 + ux * f(k), 56, "h = " + String(k), 12)
    var drawn = List[String]()
    for e in range(len(big.tail)):
        var a = big.tail[e]
        var b = big.head[e]
        var key = String(bh[a], " ", big.depth[a], " ", big.depth[b])
        if key not in drawn:
            drawn.append(key)
            s.edge(
                x0 + ux * f(bh[a]), 96 + uy * f(big.depth[a]),
                x0 + ux * f(bh[b]), 96 + uy * f(big.depth[b]),
                13, INK if big.depth[b] > big.depth[a] else PURPLE, 1.3, 7.0,
            )
    var deepest = 0
    for v in range(big.size()):
        deepest = max(deepest, big.depth[v])
    for d in range(deepest + 1):
        s.text(x0 - 46, 100 + uy * f(d), "d = " + String(d), 12, INK, "start")
        for k in range(5):
            var n = 0
            for v in range(big.size()):
                if big.depth[v] == d and bh[v] == k:
                    n += 1
            if n:
                s.circle(x0 + ux * f(k), 96 + uy * f(d), 13)
                s.label(x0 + ux * f(k), 96 + uy * f(d), String(n), 13)
    var bottom = 96 + uy * f(deepest) + 44
    s.line(16, bottom - 4, 40, bottom - 4, INK, 1.6)
    s.text(46, bottom, "birth arrow goes deeper", 13, INK, "start")
    s.line(230, bottom - 4, 254, bottom - 4, PURPLE, 1.6)
    s.text(260, bottom, "birth arrow goes shallower", 13, INK, "start")
    s.dead_key(456, bottom)
    save(s, "figures/causal/diagonal.svg", 1100, Int(bottom) + 16)


def twins() raises:
    var g = origin_history(3)[2].copy()
    var s = Scene()
    var x: List[Float64] = [150.0, 80.0, 220.0, 160.0, 280.0]
    var y = List[Float64]()
    for v in range(g.size()):
        y.append(56 + 74 * f(g.depth[v]))
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        s.edge(x[a], y[a], x[b], y[b], SMALL, INK, 1.3, 8.0)
    for v in range(g.size()):
        var twin = g.names[v] == "002" or g.names[v] == "012"
        s.circle(x[v], y[v], SMALL, ORANGE if twin else INK, 1.4, "", not g.alive[v])
        s.name(x[v], y[v], g.label(v), INK, 12)
    s.text(16, 24, "G3: swapping [1, 4] and [2, 4] keeps every edge", 13, INK, "start")
    s.text(16, 252, "but reverses a birth arrow", 13, INK, "start")
    s.dead_key(16, 278)
    save(s, "figures/causal/twins.svg", 340, 294)


# ----------------------------------------------------------------- schedule


def schedule() raises:
    """History 01^w: layer d of each graph at its earliest time."""
    var roots: List[String] = ["0", "01", "011", "0111"]
    var h = history(roots)
    var s = Scene()
    var dx = 108.0
    var dy = 34.0
    var top = 66.0
    s.text(16, 24, "History 01^w: nodes built at each time, layer by layer", 13, INK, "start")
    var offset = 0
    var last = 0
    var offsets = List[Int]()
    for k in range(len(h)):
        if k > 0:
            var delta = 0 if k == 1 else 1
            offset += delta + 1
        offsets.append(offset)
        var deepest = h[k].height() - 1
        last = max(last, offset + deepest)
    for t in range(last + 1):
        s.text(16, top + dy * f(t) + 4, "t = " + String(t), 12, INK, "start")
    for k in range(len(h)):
        var x = 100 + dx * f(k)
        s.text(x, 46, "G" + String(k + 1), 13)
        var deepest = h[k].height() - 1
        for d in range(deepest + 1):
            var n = 0
            for v in range(h[k].size()):
                if h[k].depth[v] == d:
                    n += 1
            var y = top + dy * f(offsets[k] + d)
            s.circle(x, y, 13)
            s.label(x, y, String(n), 13)
            if d > 0:
                s.edge(x, y - dy, x, y, 13, INK, 1.2, 5.0)
            # Layer d of G_(k+1) needs the layers of G_k up to delta + d.
            if k + 1 < len(h):
                var delta = 0 if k == 0 else 1
                var s2 = d - delta
                if s2 >= 0 and s2 <= h[k + 1].height() - 1:
                    s.edge(x, y, x + dx, top + dy * f(offsets[k + 1] + s2), 13, ORANGE, 1.2, 6.0)
    var bottom = top + dy * f(last) + 40
    s.line(16, bottom - 4, 40, bottom - 4, ORANGE, 1.6)
    s.text(46, bottom, "layer d of the next graph needs no more than layer d + 1", 13, INK, "start")
    s.text(46, bottom + 18, "(d for the first step, whose root is at depth 0)", 13, INK, "start")
    save(s, "figures/causal/schedule.svg", 600, Int(bottom) + 32)


def main() raises:
    causal_tree()
    diagonal()
    twins()
    schedule()
