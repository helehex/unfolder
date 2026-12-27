"""The figure of docs/higher-order.md.

Run from research/:

    mojo run -I mojo -I experiments mojo/draw_higher.mojo
"""

from figures.scene import Scene, INK
from figures.render import save
from memories import Search, unfold, Adj


def f(x: Int) -> Float64:
    return Float64(x)


def main() raises:
    var s = Scene()
    s.text(20, 22, "G3 from both roots of G2, and their union", 16, INK, "start", True)
    var g: Adj = [[1], [0]]
    var titles: List[String] = ["root 0.0", "root 0.1", "union"]
    var notes: List[String] = ["5 nodes, 4 edges", "5 nodes, 4 edges", "6 nodes, 8 edges: all"]
    for panel in range(3):
        var all_nodes = List[Int](length=6, fill=0)
        var all_edges = List[Bool](length=36, fill=False)
        for r in range(2):
            if panel < 2 and r != panel:
                continue
            var u = unfold(g, r, 1)
            var search = Search(2, 1)
            search.visit(g, r)
            for i in range(len(u.graph)):
                var a = u.vertex[i]
                var d = u.depth[i]
                var alive = d < len(search.seen[a]) and search.seen[a][d]
                all_nodes[2 * d + a] |= 3 if alive else 1
                for j in u.graph[i]:
                    # edges are indexed by 2 depth + column at both ends
                    all_edges[6 * (2 * d + a) + 2 * u.depth[j] + u.vertex[j]] = True
        var x0 = 70.0 + 170.0 * f(panel)
        s.text(x0 + 30, 48, titles[panel], 13, INK, "middle", True)
        s.text(x0 + 30, 66, notes[panel], 12)
        s.text(x0, 96, "0.0", 12)
        s.text(x0 + 60, 96, "0.1", 12)

        def px(a: Int) {imm x0} -> Float64:
            return x0 + 60.0 * f(a)

        def py(d: Int) -> Float64:
            return 118.0 + 56.0 * f(d)

        for d in range(3):
            for a in range(2):
                var here = all_nodes[2 * d + a]
                if here == 0:
                    continue
                s.circle(px(a), py(d), 4, INK, 2.8 if d == 0 and (panel == 2 or a == panel) else 1.4, "", here == 1)
        for i in range(6):
            for j in range(6):
                if not all_edges[6 * i + j]:
                    continue
                var d = i // 2
                var a = i % 2
                var e = j // 2
                var b = j % 2
                if a < b or (a == b and d < e):
                    s.edge(px(a), py(d), px(b), py(e), 4, INK, 1.2, 6.0)
    for d in range(3):
        s.text(30, 122 + 56.0 * f(d), String(d), 12)
    s.text(20, 98, "depth", 12, INK, "start")
    s.dead_key(20, 262, "dead: no walk that could go on ends there", 12)
    save(s, "figures/higher/union.svg", 500, 278)
