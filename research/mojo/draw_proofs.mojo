"""One walk with two causal pasts, drawn as the two proofs laid over each other
(docs/rule/causal.md, "Proofs of a walk").

    mojo run -I mojo mojo/draw_proofs.mojo
"""

from figures.render import save
from figures.scene import Scene, INK, ORANGE, BLUE, PURPLE
from unfolding.lazy import Walker
from unfolding.proofs import Proofs

comptime R = 4.0
comptime ROW = 66.0
comptime SLOT = 215.0


def choices_of(labels: List[List[Int]]) raises -> List[Int]:
    """The move taken each time, from the labels a walk passes."""
    var w = Walker()
    var out = List[Int]()
    for m in range(1, len(labels)):
        var open = w.moves()
        for i in range(len(open) + 1):
            var next = w.copy()
            next.take(open, i)
            if next.label() == labels[m]:
                out.append(i)
                w = next^
                break
        if len(out) != m:
            raise Error("not a walk")
    return out^


def made_by(p: Proofs, past: List[Int], k: Int, v: Int) raises -> Int:
    """The event of the past that makes node v of G_(k+1)."""
    for y in past:
        if p.level[y] == k and not p.jump(y) and p.head[y] == v:
            return y
    for y in past:
        if p.level[y] == k and p.jump(y):
            return y  # v is the root
    raise Error("no event makes the node")


def direct(mut p: Proofs, past: List[Int], x: Int) raises -> List[Int]:
    """The direct causes of x in the past: the event that makes the node stepped
    from, then the edge walked, if the step is not a stay."""
    var k = p.level[x]
    var out = List[Int]()
    if k == 0:
        return out^
    if p.jump(x):
        out.append(made_by(p, past, k - 1, p.walker.levels[k - 1].root))
        return out^
    out.append(made_by(p, past, k, p.tail[x]))
    var walked = p._walked(x)
    if walked >= 0:
        out.append(walked)
    return out^


def main() raises:
    # the shortest kind of walk with two causal pasts (causal.md)
    var labels: List[List[Int]] = [
        [], [1], [1, 2], [1, 2, 3], [1, 2, 3, 4], [2, 3, 4, 5], [1, 4, 5, 6],
        [2, 3, 4, 7], [2, 3, 4, 7, 8], [1, 2, 5, 6, 9],
    ]
    var p = Proofs(Walker(), choices_of(labels))
    var complete = True
    var pasts = p.all(complete)
    if len(pasts) != 2 or not complete:
        raise Error("expected two causal pasts")
    # the smaller past first
    if len(pasts[0]) > len(pasts[1]):
        var first = pasts.pop(0)
        pasts.append(first^)

    var group = Dict[Int, Int]()  # 1 or 2: in that past only; 3: in both
    for i in range(2):
        for x in pasts[i]:
            group[x] = group.get(x, 0) + i + 1
    var events = List[Int]()
    var last = 0
    for x in group.keys():
        events.append(x)
        last = max(last, p.time(x))

    var colour: List[String] = ["", BLUE, PURPLE, INK]
    # columns: the first past's own events left, shared ones middle, the second's right
    var column: List[Float64] = [0, 0.8, 4.15, 1.9]
    var x_of = Dict[Int, Float64]()
    var y_of = Dict[Int, Float64]()
    for t in range(last + 1):
        for g in [1, 3, 2]:
            var row = List[String]()
            var here = Dict[String, Int]()
            for x in events:
                if p.time(x) == t and group[x] == g:
                    var key = String(p.level[x], " ", p.name(x))
                    row.append(key)
                    here[key] = x
            sort(row)
            for i in range(len(row)):
                var x = here[row[i]]
                var shift = Float64(i) - Float64(len(row) - 1) / 2
                x_of[x] = 40 + SLOT * (column[g] + shift * (1.0 if g == 3 else 0.9))
                y_of[x] = 96 + ROW * Float64(t) + (14.0 if i % 2 else 0.0)

    var width = 40 + SLOT * 5.25
    var s = Scene()
    s.text(20, 26, "One walk of 9 moves, two causal pasts", 16, INK, "start", True)
    s.text(20, 46, "each event under the node it steps from (solid) and the edge it walks (dashed)", 13, INK, "start")
    for t in range(last + 1):
        var y = 96 + ROW * Float64(t)
        s.line(52, y, width - 10, y, INK, 0.6, "1 5", 0.3)
        s.text(20, y + 4, String("t ", t), 12, INK, "start")

    for i in range(2):
        for x in pasts[i]:
            var causes = direct(p, pasts[i], x)
            for n in range(len(causes)):
                var y = causes[n]
                # a line both pasts have is drawn once
                var both = group[x] == 3 and group[y] == 3
                if both and i:
                    continue
                var c = colour[3 if both else i + 1]
                s.edge(x_of[y], y_of[y], x_of[x], y_of[x], R + 2, c, 1.4, 0.0, "4 3" if n else "")

    for x in events:
        var c = colour[group[x]]
        s.circle(x_of[x], y_of[x], R, c, 1.8)
        var words = p.name(x)
        if p.jump(x):
            words = String("jump into G", p.level[x] + 1)
        else:
            words = String("G", p.level[x] + 1, " ", words)
        for m in range(1, len(p.moves)):
            if p.moves[m] == x:
                words += String("  · move ", m)
        s.text(x_of[x] + R + 4, y_of[x] - 5, words, 10, c, "start")

    var foot = 96 + ROW * Float64(last) + 46
    var notes: List[String] = [
        "Grey: in every past. Blue: in the smaller one only. Purple: in the larger one only.",
        "Move 9 walks the edge [1,2,5,6][2,3,4,7]. That edge is a step from the node [1,2,5,6] of G5, which either proof can make.",
        "Each past is a smallest one: nothing can be left out of it. Causes are above effects.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 12, INK, "start")
    save(s, "figures/causal/proofs.svg", Int(width), Int(foot + 60))
