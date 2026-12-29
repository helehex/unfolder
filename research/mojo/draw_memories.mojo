"""Figures of docs/other-rules/repeat-rules.md.

Run from research/:

    mojo run -I mojo -I experiments mojo/draw_memories.mojo
"""

from figures.scene import Scene, INK, ORANGE, BLUE, GREEN
from figures.render import save
from unfolding.repeats import unfold, distances, Adj, TRAIL, length_sets, has, EdgeBirth, Search, advance, length_sets_under


def f(x: Int) -> Float64:
    return Float64(x)


# ----------------------------------------------------- G3 under three memories


def panel(mut s: Scene, memory: Int, x0: Float64, title: String, note: String) raises:
    """G3 of the always-origin history: columns are the vertices of G2, rows depths."""
    var point: Adj = [List[Int]()]
    var two = unfold(point, 0, memory)
    var three = unfold(two.graph, 0, memory)
    var reach = length_sets(two.graph, 0, memory)
    var width = len(two.graph)
    var r = 4.0
    var dx = 58.0
    var dy = 46.0

    def px(a: Int) {imm x0, imm dx} -> Float64:
        return x0 + dx * f(a)

    def py(d: Int) {imm dy} -> Float64:
        return 122.0 + dy * f(d)

    var mid = x0 + dx * f(width - 1) / 2
    s.text(mid, 46, title, 14, INK, "middle", True)
    s.text(mid, 66, note, 12)
    for a in range(width):
        s.text(px(a), 98, String(a), 12)
    var n = len(three.graph)
    for i in range(n):
        var a = three.vertex[i]
        var d = three.depth[i]
        var alive = has(reach, a, d)
        s.circle(px(a), py(d), r, INK, 2.8 if d == 0 else 1.4, "", not alive)
        for j in three.graph[i]:
            var b = three.vertex[j]
            var e = three.depth[j]
            # birth arrow: from the smaller word to the larger one
            if a < b or (a == b and d < e):
                s.edge(px(a), py(d), px(b), py(e), r, INK, 1.1, 5.5)


def worlds() raises:
    var s = Scene()
    s.text(20, 22, "G3 under three memories", 16, INK, "start", True)
    panel(s, 1, 62, "repeated vertex", "5 nodes, 4 edges")
    panel(s, TRAIL, 214, "repeated edge", "16 nodes, 21 edges")
    panel(s, 2, 430, "repeated directed edge", "23 nodes, 42 edges")
    for d in range(9):
        s.text(26, 126 + 46.0 * f(d), String(d), 12)
    s.text(20, 98, "depth", 12, INK, "start")
    s.text(20, 530, "Columns are vertices of G2 (two of them on the left, three in the others).", 12, INK, "start")
    s.text(20, 550, "On the right, column u holds every length from dist(u) to A - dist(u), with A = 7.", 12, INK, "start")
    s.dead_key(20, 574, "dead: no walk that could go on ends there", 12)
    save(s, "figures/memories/worlds.svg", 600, 588)


# ------------------------------------------------------- macro steps joined


def joined(mut s: Scene, copy: Bool, x0: Float64, title: String, note: String) raises:
    """H3 of the tower: H2 on top, U(H2) below, joined to it."""
    # H2 is the point 0 and U(point), the edge 1 - 2, joined by 0 - 1 (copy)
    # or by both 0 - 1 and 0 - 2 (projection). Its new root is 1.
    var root = 1
    var h: Adj = [[1], [0, 2], [1]]
    if not copy:
        h = [[1, 2], [0, 2], [0, 1]]
    var next = unfold(h, root, 1)
    var r = 4.0
    var dx = 110.0
    var order: List[Int] = [0, 1, 2]

    def px(a: Int) {imm x0, imm dx} -> Float64:
        return x0 + dx * f(a)

    def py(d: Int) -> Float64:
        return 200.0 + 64.0 * f(d)

    s.text(px(1), 46, title, 14, INK, "middle", True)
    s.text(px(1), 66, note, 12)
    var top = 112.0
    for a in order:
        s.circle(px(a), top, r, BLUE, 2.8 if a == root else 1.4)
    s.text(px(0), top - 14, "H1", 12, BLUE)
    s.text(px(1), top - 14, "root", 12, BLUE)
    for a in order:
        for b in h[a]:
            if a < b:
                if b == a + 1:
                    s.edge(px(a), top, px(b), top, r, BLUE, 1.2, 6.0)
                else:
                    s.path(
                        "M " + String(px(a) + 2) + " " + String(top - 5) + " Q " + String(px(1))
                        + " " + String(top - 44) + " " + String(px(b) - 2) + " " + String(top - 5),
                        BLUE, 1.2,
                    )
                    var tx = px(b) - px(1)
                    var ty = 39.0
                    var length = (tx * tx + ty * ty) ** 0.5
                    s.head(px(b) - 2, top - 5, tx / length, ty / length, BLUE, 6.0)
    var reach = length_sets(h, root, 1)
    var n = len(next.graph)
    var first = List[Bool](length=3, fill=True)
    for i in range(n):
        var a = next.vertex[i]
        var d = next.depth[i]
        var alive = has(reach, a, d)
        s.circle(px(a), py(d), r, INK, 2.8 if d == 0 else 1.4, "", not alive)
        var join = True
        if copy:
            join = first[a]
            first[a] = False
        if join:
            # a bow to the left of the column, wider for deeper nodes
            var bow = 0.0 if d == 0 else 20.0 + 20.0 * f(d)
            s.path(
                "M " + String(px(a)) + " " + String(top + 5) + " Q " + String(px(a) - bow)
                + " " + String((top + py(d)) / 2) + " " + String(px(a) - (0.0 if d == 0 else 4.0))
                + " " + String(py(d) - (5.0 if d == 0 else 3.0)),
                ORANGE, 1.1, "4 3",
            )
        for j in next.graph[i]:
            var b = next.vertex[j]
            var e = next.depth[j]
            if a < b or (a == b and d < e):
                s.edge(px(a), py(d), px(b), py(e), r, INK, 1.1, 5.5)


def ladders() raises:
    var s = Scene()
    s.text(20, 22, "Two ways to join a graph to its unfolding (third graph of each tower)", 16, INK, "start", True)
    joined(s, True, 90, "by the copy", "10 nodes, 12 edges")
    joined(s, False, 420, "by the projection", "13 nodes, 28 edges")
    s.line(20, 426, 52, 426, BLUE, 1.2)
    s.text(60, 430, "the graph before", 12, INK, "start")
    s.line(190, 426, 222, 426, INK, 1.2)
    s.text(230, 430, "its unfolding, depth downwards", 12, INK, "start")
    s.line(440, 426, 472, 426, ORANGE, 1.1, "4 3")
    s.text(480, 430, "joins", 12, INK, "start")
    s.dead_key(20, 456, "dead: no walk that could go on ends there", 12)
    save(s, "figures/memories/towers.svg", 690, 470)


# ------------------------------------------- the lengths on one small graph


def lengths() raises:
    """D(u) on the 2 x 3 grid from a corner, under three memories."""
    var g: Adj = [[1, 3], [0, 2, 4], [1, 5], [0, 4], [1, 3, 5], [2, 4]]
    var s = Scene()
    s.text(20, 22, "Which lengths reach each vertex u, from r = 0", 16, INK, "start", True)

    # the graph
    var at_x: List[Float64] = [40, 100, 160, 40, 100, 160]
    var at_y: List[Float64] = [56, 56, 56, 108, 108, 108]
    for u in range(6):
        for w in g[u]:
            if u < w:
                s.edge(at_x[u], at_y[u], at_x[w], at_y[w], 10, INK, 1.2, 0.0)
    for u in range(6):
        s.circle(at_x[u], at_y[u], 10, INK, 2.8 if u == 0 else 1.4)
        s.label(at_x[u], at_y[u], "r" if u == 0 else String(u), 10)

    var memories: List[Int] = [1, TRAIL, 2]
    var names: List[String] = ["repeated vertex", "repeated edge", "repeated directed edge"]
    var colors: List[String] = [ORANGE, BLUE, INK]
    for i in range(3):
        var y = 56.0 + 24.0 * f(i)
        s.circle(218, y, 4, colors[i], 2.0)
        s.text(230, y + 4, names[i], 12, colors[i], "start")

    var x0 = 70.0
    var dx = 24.0
    var total = 20  # A = 2 |E| + |V|
    for d in range(total + 1):
        s.text(x0 + dx * f(d), 146, String(d), 11)
    s.text(28, 146, "u", 12)
    var dist = distances(g, 0)
    var reach = List[List[List[Bool]]]()
    for memory in memories:
        reach.append(length_sets(g, 0, memory))
    for u in range(6):
        var top = 164.0 + 40.0 * f(u)
        s.text(28, top + 14, "r" if u == 0 else String(u), 12)
        s.line(48, top + 30, x0 + dx * f(total) + 12, top + 30, INK, 0.8, "1 3", 0.5)
        for i in range(3):
            var y = top + 10.0 * f(i)
            for d in range(total + 1):
                var found = has(reach[i], u, d)
                if found:
                    s.circle(x0 + dx * f(d), y, 3.5, colors[i], 2.0)
                if i == 2 and found != (dist[u] <= d and d <= total - dist[u]):
                    raise Error("the drawing contradicts the theorem")
    s.text(20, 424, "Directed edges: every length from dist(u) to A - dist(u), here A = 20. Paths keep parity; edge trails miss 2 and 3 at r.", 12, INK, "start")
    save(s, "figures/memories/lengths.svg", 610, 440)


# ------------------------------------------- one set of nodes, a colour per rule


def square() raises:
    """U(square, r) under three memories at once: each edge is drawn once for
    every rule that has it. Columns are vertices up to symmetry, rows depths."""
    var g: Adj = [[1, 3], [0, 2], [1, 3], [2, 0]]
    var memories: List[Int] = [1, TRAIL, 2]
    var colors: List[String] = [ORANGE, BLUE, INK]
    var reach = List[List[List[Bool]]]()
    for memory in memories:
        reach.append(length_sets(g, 0, memory))

    def found(i: Int, u: Int, d: Int) {imm reach} -> Bool:
        return has(reach[i], u, d)

    var s = Scene()
    s.text(20, 22, "One graph, a colour for each rule", 16, INK, "start", True)
    var names: List[String] = ["repeated vertex", "repeated edge", "repeated directed edge"]
    for i in range(3):
        var y = 46.0 + 20.0 * f(i)
        s.line(24, y - 4, 52, y - 4, colors[i], 1.8)
        s.text(60, y, names[i], 12, colors[i], "start")
    # Vertices 1 and 3 are mirror images, so they share a column.
    var x0 = 100.0
    var dx = 130.0
    var dy = 54.0

    def px(a: Int) {imm x0, imm dx} -> Float64:
        return x0 + dx * f(a)

    def py(d: Int) {imm dy} -> Float64:
        return 144.0 + dy * f(d)

    var titles: List[String] = ["r", "1 and 3", "2"]
    for a in range(3):
        s.text(px(a), 120, titles[a], 13)
    s.text(24, 120, "depth", 12, INK, "start")
    var deepest = 13
    for d in range(deepest + 1):
        s.text(36, py(d) + 4, String(d), 12)
    var r = 4.0
    # edges ud - w(d+1): one line for each rule whose D(u) holds d
    for d in range(deepest):
        for u in range(3):
            # the columns form a path: r - (1 and 3) - 2
            for w in range(max(0, u - 1), min(2, u + 1) + 1):
                var x1 = px(u)
                var y1 = py(d)
                var x2 = px(w)
                var y2 = py(d + 1)
                var nx = y2 - y1
                var ny = x1 - x2
                var length = (nx * nx + ny * ny) ** 0.5
                nx /= length
                ny /= length
                for i in range(3):
                    if found(i, u, d):
                        var off = 4.0 * f(i - 1)
                        # birth arrow, on the line of the largest rule only
                        var arrow = 5.5 if i == 2 else 0.0
                        if w < u:
                            s.edge(x2 + off * nx, y2 + off * ny, x1 + off * nx, y1 + off * ny, r, colors[i], 1.1, arrow)
                        else:
                            s.edge(x1 + off * nx, y1 + off * ny, x2 + off * nx, y2 + off * ny, r, colors[i], 1.1, arrow)
    for a in range(3):
        for d in range(deepest + 1):
            var here = found(2, a, d)
            var near = g[a].copy()
            near.append(a)
            for w in near:
                if d > 0 and found(2, w, d - 1):
                    here = True
            if d == 0 and a == 0:
                here = True
            if here:
                s.circle(px(a), py(d), r, INK, 2.8 if d == 0 else 1.4, "", not found(2, a, d))
    s.dead_key(20, py(deepest) + 34, "dead under all three rules", 12)
    save(s, "figures/memories/square.svg", 420, Int(py(deepest)) + 50)


# ------------------------------------------------------------- a walk for each


def walk_panel(mut s: Scene, x0: Float64, walk: List[Int], color: String, title: String, note: String):
    """The longest walk from r on the square: numbered steps, a loop for a stay."""
    var side = 96.0
    var at_x: List[Float64] = [x0, x0 + side, x0 + side, x0]
    var at_y: List[Float64] = [110.0, 110.0, 110.0 + side, 110.0 + side]
    s.text(x0 + side / 2, 50, title, 13, color, "middle", True)
    s.text(x0 + side / 2, 68, note, 12)
    for u in range(4):
        var w = (u + 1) % 4
        s.edge(at_x[u], at_y[u], at_x[w], at_y[w], 10, INK, 0.8, 0.0, "2 4", 0.6)
    var cx = x0 + side / 2
    var cy = 110.0 + side / 2
    for i in range(len(walk) - 1):
        var u = walk[i]
        var w = walk[i + 1]
        if u == w:
            # a stay: a small loop outside the corner, with its number beyond
            var ox = -1.0 if at_x[u] < cx else 1.0
            var oy = -1.0 if at_y[u] < cy else 1.0
            s.circle(at_x[u] + 12 * ox, at_y[u] + 12 * oy, 8, color, 1.3)
            s.text(at_x[u] + 26 * ox, at_y[u] + 26 * oy + 4, String(i + 1), 11, color)
            continue
        var dx = at_x[w] - at_x[u]
        var dy = at_y[w] - at_y[u]
        var length = (dx * dx + dy * dy) ** 0.5
        # each direction keeps to its own side of the edge
        var nx = -dy / length * 5.0
        var ny = dx / length * 5.0
        s.edge(at_x[u] + nx, at_y[u] + ny, at_x[w] + nx, at_y[w] + ny, 11, color, 1.4, 7.0)
        var side_in = 1.0 if (nx * (cx - at_x[u]) + ny * (cy - at_y[u])) > 0 else -1.0
        var away = 3.0 if side_in > 0 else 2.8
        s.text((at_x[u] + at_x[w]) / 2 + nx * away, (at_y[u] + at_y[w]) / 2 + ny * away + 4, String(i + 1), 11, color)
    for u in range(4):
        s.circle(at_x[u], at_y[u], 10, INK, 2.8 if u == 0 else 1.4)
        var names: List[String] = ["r", "1", "2", "3"]
        s.label(at_x[u], at_y[u], names[u], 10)


def walks() raises:
    var s = Scene()
    s.text(20, 22, "A longest walk from r before its repeat, under each rule", 16, INK, "start", True)
    var paths: List[Int] = [0, 1, 2, 3]
    var trail: List[Int] = [0, 0, 1, 1, 2, 2, 3, 3, 0]
    var directed: List[Int] = [0, 0, 1, 1, 2, 2, 3, 3, 0, 3, 2, 1, 0]
    walk_panel(s, 56, paths, ORANGE, "repeated vertex", "3 steps")
    walk_panel(s, 250, trail, BLUE, "repeated edge", "8 steps")
    walk_panel(s, 444, directed, INK, "repeated directed edge", "12 steps")
    s.text(20, 262, "Numbers give the order. A small loop is a stay. Dotted lines are the square itself.", 12, INK, "start")
    save(s, "figures/memories/walks.svg", 600, 278)


# ----------------------------------------------------- no two edges from one node


def birth() raises:
    """G3 under `EdgeBirth`, coloured by birth node, with one of its longest walks."""
    var g: Adj = [List[Int]()]
    var rule = EdgeBirth()
    _ = advance(g, rule, 0)
    var step = advance(g, rule, 0)  # g is now G3, `step` the unfolding onto it
    var search = Search(len(g), rule.copy())
    search.visit(g, 0)
    var walk = search.longest.copy()
    var reach = length_sets_under(g, 0, rule)

    var s = Scene()
    s.text(20, 22, "A walk ends on its first repeated birth node among its edges: a longest walk on G3", 16, INK, "start", True)

    def px(a: Int) {imm step} -> Float64:
        return 90.0 + 110.0 * f(step.vertex[a])

    def py(a: Int) {imm step} -> Float64:
        return 70.0 + 62.0 * f(step.depth[a])

    # a colour per birth node, in the order the nodes were born
    var colours: List[String] = [BLUE, ORANGE, GREEN]
    for a in range(len(g)):
        for i in range(len(g[a])):
            var b = g[a][i]
            # arrows point at birth: the first differing coordinate increases
            if (step.vertex[a], step.depth[a]) >= (step.vertex[b], step.depth[b]):
                continue
            var walked = False
            for t in range(1, len(walk)):
                if min(walk[t - 1], walk[t]) == a and max(walk[t - 1], walk[t]) == b:
                    walked = True
            s.edge(px(a), py(a), px(b), py(b), 6, colours[rule.classes[a][i]], 4.0 if walked else 1.2, 6.0, "", 1.0)
    for a in range(len(g)):
        s.circle(px(a), py(a), 6.0, INK, 1.8, "", not has(reach, step.vertex[a], step.depth[a]))
    # number the steps; a stay is a small ring beside its node
    for t in range(1, len(walk)):
        var a = walk[t - 1]
        var b = walk[t]
        if a == b:
            s.circle(px(a) - 13, py(a), 6.0, INK, 1.4)
            s.text(px(a) - 26, py(a) + 4, String(t), 12, INK, "end", True)
        else:
            # off the middle of a slanted edge, where edges cross
            var along = 0.5 if px(a) == px(b) else 0.72
            s.text(px(a) + along * (px(b) - px(a)) + 9, py(a) + along * (py(b) - py(a)) - 5, String(t), 12, INK, "start", True)

    var names: List[String] = ["born on G1", "born on G2, at its node 0", "born on G2, at its node 1"]
    for i in range(3):
        var y = 362.0 + 18.0 * f(i)
        s.line(24, y - 4, 52, y - 4, colours[i], 2.5)
        s.text(60, y, names[i], 12, colours[i], "start")
    s.text(20, 424, "Thick: walked. Ring: a stay. Dashed: no walk goes on. Every further step would use a birth node again.", 11, INK, "start")
    save(s, "figures/memories/birth.svg", 560, 440)


# ----------------------------------------------------------------- on a cycle


def check_cycles() raises:
    """The formulas of docs/other-rules/repeat-rules.md, section 3.5, on C_3 .. C_7."""
    for n in range(3, 8):
        var g = Adj()
        for u in range(n):
            g.append([(u + n - 1) % n, (u + 1) % n])
        var memories: List[Int] = [1, TRAIL, 2]
        for i in range(3):
            var reach = length_sets(g, 0, memories[i])
            for u in range(n):
                var a = min(u, n - u)
                for d in range(3 * n + 2):
                    var want = a <= d and d <= 3 * n - a
                    if i == 0:
                        want = d == u or (u > 0 and d == n - u)
                    if i == 1:
                        if u == 0:
                            want = d <= 1 or (n <= d and d <= 2 * n)
                        else:
                            want = (a <= d and d <= 2 * a + 1) or (n - a <= d and d <= 2 * (n - a) + 1)
                    var found = has(reach, u, d)
                    if found != want:
                        raise Error("cycle formula fails at n = " + String(n))
    print("cycle formulas hold on C_3 .. C_7")


def main() raises:
    check_cycles()
    birth()
    square()
    walks()
    lengths()
    worlds()
    ladders()
