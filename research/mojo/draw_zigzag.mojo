"""The zigzag G1 -> G2 <- G1 and its unfolding (docs/higher-order.md, section 3).

Run from research/:

    mojo run -I mojo -I experiments mojo/draw_zigzag.mojo
"""

from figures.scene import Scene, INK, ORANGE, BLUE
from figures.render import save
from memories import Adj, Search
from zigzag import zigzag


def column(name: Int) -> Float64:
    return 250.0 + 90.0 * Float64(name)


def row(t: Int) -> Float64:
    return 92.0 + 68.0 * Float64(t)


def main() raises:
    var point: Adj = [List[Int]()]
    var words: List[String] = ["0", "00", "01"]
    var one = zigzag(point, 1, False)
    var two = zigzag(point, 2, False)
    var lone = Search(len(one), 1)
    lone.visit(one, 0)
    var both = Search(len(two), 1)
    both.visit(two, 0)

    var s = Scene()
    s.text(20, 22, "Unfolding the zigzag G1 -> G2 <- G1", 16, INK, "start", True)

    # the zigzag itself; its node 3 is the second copy of G1
    var x: List[Float64] = [40.0, 90.0, 90.0, 140.0]
    var y: List[Float64] = [140.0, 140.0, 210.0, 140.0]
    var names: List[String] = ["0", "00", "01", "0"]
    for a in range(4):
        for b in two[a]:
            if a < b:
                var color = ORANGE if b == 3 else INK
                s.edge(x[a], y[a], x[b], y[b], 12, color, 1.2, 0.0)
    for a in range(4):
        s.circle(x[a], y[a], 12, ORANGE if a == 3 else INK, 2.8 if a == 0 else 1.2)
        s.label(x[a], y[a], names[a], 12)
    s.text(90, 112, "Z", 13)

    # the new graph: a node is (name, time)
    var alive = List[List[Bool]]()
    var old = List[List[Bool]]()
    var new = List[List[Bool]]()
    for _ in range(3):
        alive.append(List[Bool](length=6, fill=False))
        old.append(List[Bool](length=6, fill=False))
        new.append(List[Bool](length=6, fill=False))
    for pass_ in range(2):
        ref z = one if pass_ == 0 else two
        ref seen = lone.seen if pass_ == 0 else both.seen
        for a in range(len(z)):
            for d in range(len(seen[a])):
                if not seen[a][d]:
                    continue
                var u = a % 3
                alive[u][d] = True
                var near = z[a].copy()
                near.append(a)
                for b in near:
                    var w = b % 3
                    if pass_ == 0:
                        old[u][d] = True
                        old[w][d + 1] = True
                    new[u][d] = True
                    new[w][d + 1] = True
    var had = List[Int]()
    for a in range(len(one)):
        for d in range(len(lone.seen[a])):
            if lone.seen[a][d]:
                var near = one[a].copy()
                near.append(a)
                for b in near:
                    had.append((d * 3 + a % 3) * 3 + b % 3)
    for a in range(len(two)):
        for d in range(len(both.seen[a])):
            if not both.seen[a][d]:
                continue
            var near = two[a].copy()
            near.append(a)
            for b in near:
                var extra = (d * 3 + a % 3) * 3 + b % 3 not in had
                s.edge(
                    column(a % 3), row(d), column(b % 3), row(d + 1), 10,
                    ORANGE if extra else INK, 1.0, 6.0,
                )
    # Max's walk 0 -> 00 -> 01 <- 0
    var walk: List[Int] = [0, 1, 2, 0]
    for t in range(3):
        s.edge(column(walk[t]), row(t), column(walk[t + 1]), row(t + 1), 10, BLUE, 2.4, 8.0)
    for u in range(3):
        s.text(column(u), 54, words[u], 13)
        for t in range(6):
            if new[u][t]:
                s.circle(column(u), row(t), 10, INK if old[u][t] else ORANGE, 2.8 if t == 0 else 1.2, "", not alive[u][t])
    for t in range(5):
        s.text(214, row(t) + 4, String("t = ", t), 12)

    var foot = row(4) + 40
    s.line(20, foot, 52, foot, BLUE, 2.4)
    s.text(60, foot + 4, "the walk 0, 00, 01, 0", 12, INK, "start")
    s.text(20, foot + 26, "black: the second 0 is the same node (10 nodes)", 12, INK, "start")
    s.text(20, foot + 44, "orange: added when it is a fresh copy (13 nodes)", 12, ORANGE, "start")
    s.dead_key(20, foot + 68, "dead among the 13: only lassos end there", 12)
    save(s, "figures/higher/zigzag.svg", 480, Int(foot + 84))
