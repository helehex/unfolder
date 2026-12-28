"""Every walk through one node of the total unfolding: red on the way there,
green from there on.

    mojo run -I mojo mojo/draw_cone.mojo 1 4 7 10     # the node [1, 4, 7, 10]

The colours come from the walks themselves, one by one, up to the jump that would
leave the node's graph; the merged drawing has paths that no walk takes, and
those stay grey. Written to build/figures/total/cone.svg.
"""

from std.sys import argv

from figures.scene import Scene, INK, BLUE, GREEN, ORANGE, PURPLE, RED
from figures.render import save
from figures.total_layout import born_back, by_column
from unfolding.lazy import Walker
from unfolding.total import Level, total_unfolding, list_text, time


struct Cone(Movable):
    """The moves of every walk through `node`, each a pair of labels: its length
    and place at both ends."""

    var node: List[Int]
    var into: Dict[String, List[Int]]
    var out: Dict[String, List[Int]]
    var walks: Int
    """The walks that reach the node, told apart up to their arrival."""

    def __init__(out self, var node: List[Int]):
        self.node = node^
        self.into = Dict[String, List[Int]]()
        self.out = Dict[String, List[Int]]()
        self.walks = 0

    def follow(mut self, levels: List[Level], w: Walker, mut trail: List[List[Int]], passed: Bool) raises:
        """Every way on from `w`, which has made the moves `trail`."""
        var here = w.label()
        var through = passed
        if here == self.node:
            through = True
            self.walks += 1
            for move in trail:
                self.into[list_text(move)] = move.copy()
        var walker = w.copy()
        var open = walker.moves()
        # the last choice is the jump, unless it would leave the node's graph
        for i in range(len(open) + Int(len(here) < len(self.node))):
            var next = walker.copy()
            next.take(open, i)
            var there = next.label()
            var move: List[Int] = [
                len(here), levels[len(here)].find(here), len(there), levels[len(there)].find(there),
            ]
            if through:
                self.out[list_text(move)] = move.copy()
            trail.append(move^)
            self.follow(levels, next, trail, through)
            _ = trail.pop()


def merge_cone(levels: List[Level], node: List[Int], cone: Cone) raises -> Tuple[Int, Int]:
    """How many moves lie on a downward path of the merge into `node`, and out of
    it. Raises unless every move of the walks is one of the merge's."""
    var moves = List[List[Int]]()  # every arrow and jump, earlier end first
    var latest = 0
    for k in range(len(levels)):
        ref level = levels[k]
        for e in range(len(level.tail)):
            var a = level.tail[e]
            var b = level.head[e]
            if time(level.words[a]) > time(level.words[b]):
                a, b = b, a
            moves.append([k, a, k, b])
        for e in range(len(level.from_) if k + 1 < len(levels) else 0):
            moves.append([k, level.from_[e], k + 1, level.to[e]])
    var by_time = List[List[Int]]()
    for move in moves:
        latest = max(latest, time(levels[move[0]].words[move[1]]))
    for t in range(latest + 1):
        for i in range(len(moves)):
            if time(levels[moves[i][0]].words[moves[i][1]]) == t:
                by_time.append(moves[i].copy())
    var all = Dict[String, Bool]()
    var after = Dict[String, Bool]()
    var before = Dict[String, Bool]()
    after[list_text(node)] = True
    before[list_text(node)] = True
    var into = 0
    var out = 0
    for move in by_time:
        all[list_text(move)] = True
        if list_text(levels[move[0]].words[move[1]]) in after:
            after[list_text(levels[move[2]].words[move[3]])] = True
            out += 1
    for i in reversed(range(len(by_time))):
        ref move = by_time[i]
        if list_text(levels[move[2]].words[move[3]]) in before:
            before[list_text(levels[move[0]].words[move[1]])] = True
            into += 1
    for entry in cone.into.keys():
        if entry not in all:
            raise Error("a walk takes a move the merge lacks: " + entry)
    for entry in cone.out.keys():
        if entry not in all:
            raise Error("a walk takes a move the merge lacks: " + entry)
    return (into, out)


def main() raises:
    var args = argv()
    var node = List[Int]()
    for i in range(1, len(args)):
        node.append(atol(args[i]))
    var depth = len(node) + 1
    if depth < 2 or depth > 5:
        raise Error("give a node of G2 .. G5 by its label, such as 1 4 7 10")
    var levels = total_unfolding(depth)
    var k = depth - 1
    var target = levels[k].find(node)

    var cone = Cone(node.copy())
    var trail = List[List[Int]]()
    cone.follow(levels, Walker(), trail, False)

    var palette: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    var place = by_column(levels, depth)
    var s = Scene()
    var name = list_text(node).replace(" ", "")
    place.frame(s, String("Every walk through ", name, ": red on the way there, green from there on."), palette)

    # every arrow of the merge, faint
    for a in range(depth):
        for e in range(len(levels[a].tail)):
            var u = levels[a].tail[e]
            var v = levels[a].head[e]
            s.edge(place.x[a][u], place.y[a][u], place.x[a][v], place.y[a][v], 3, INK, 0.6, 0.0, opacity=0.25)

    def paint(moves: Dict[String, List[Int]], colour: String) raises {mut s, imm place, imm levels}:
        for entry in moves.items():
            ref m = entry.value
            var jump = m[0] != m[2]
            var a = 0  # the arrow's tail, as born
            if born_back(levels[m[0]].words[m[1]], levels[m[2]].words[m[3]]):
                a = 2
            var b = 2 - a
            s.edge(place.x[m[a]][m[a + 1]], place.y[m[a]][m[a + 1]], place.x[m[b]][m[b + 1]], place.y[m[b]][m[b + 1]], 3, colour, 1.0 if jump else 1.6, 5.0, "6 4" if jump else "")

    paint(cone.into, RED)
    paint(cone.out, GREEN)
    for a in range(depth):
        for u in range(levels[a].size()):
            s.circle(place.x[a][u], place.y[a][u], 3, INK, 1.0)
    s.circle(place.x[k][target], place.y[k][target], 6, INK, 3.0)
    s.text(place.x[k][target] + 9, place.y[k][target] - 7, name, 11, INK, "start", True)

    var notes: List[String] = [
        "Solid: a step. Dashed: a jump, to the top of a column in the next group. Every move goes one row down; arrows point at birth.",
        "A coloured edge is taken by some walk through the node. Not every coloured path is such a walk.",
        "Green stops at the jumps out of the node's graph.",
    ]
    for i in range(len(notes)):
        s.text(20, place.foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, "build/figures/total/cone.svg", Int(place.width), Int(place.foot + 60))
    var merged = merge_cone(levels, node, cone)
    print(name, ":", cone.walks, "ways there,", len(cone.into), "moves before,", len(cone.out), "moves after")
    print("paths of the merge alone would colour", merged[0], "before and", merged[1], "after")
