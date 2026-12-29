"""The figure of docs/hardness/compute.md: four words make every node near the root.

Run from research/: mojo run -I mojo mojo/draw_shallow.mojo

The nodes within distance 2 of the origin, in G1 to G5 of the always-origin
history. Each row is one graph; an arrow repeats one letter of a word.
"""

from unfolding.ball import Ball, key, step, stutter
from figures.scene import Scene, INK, ORANGE, NODE
from figures.render import save

comptime RADIUS = 2
comptime GRAPHS = 5
comptime DX = 40.0
comptime DY = 92.0
comptime LEFT = 40.0
comptime TOP = 40.0


def before(a: List[Int], b: List[Int]) -> Bool:
    """By distance from the origin, the last letter, then letter by letter."""
    if a[len(a) - 1] != b[len(b) - 1]:
        return a[len(a) - 1] < b[len(b) - 1]
    for i in range(len(a)):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def main() raises:
    var rows = List[List[List[Int]]]()
    var ball = Ball()
    var widest = 0
    for n in range(GRAPHS):
        if n > 0:
            ball = step(ball, 0, RADIUS)
        var words = ball.words.copy()
        for i in range(1, len(words)):
            var j = i
            while j > 0 and before(words[j], words[j - 1]):
                words.swap_elements(j, j - 1)
                j -= 1
        widest = max(widest, len(words))
        rows.append(words^)

    var width = Int(LEFT + DX * Float64(widest) + 20)
    var height = Int(TOP + DY * Float64(GRAPHS - 1) + 86)
    var centre = LEFT + DX * Float64(widest) / 2

    var s = Scene()
    var x = List[Dict[String, Float64]]()
    var seeds = List[String]()
    for n in range(GRAPHS):
        var at = Dict[String, Float64]()
        var y = TOP + DY * Float64(n)
        var w = List[Int](length=n, fill=0)
        s.text(8, y + 4, "G" + String(n + 1), 12, INK, "start")
        for k in range(len(rows[n])):
            ref word = rows[n][k]
            var px = centre + DX * (Float64(k) - Float64(len(rows[n]) - 1) / 2)
            at[key(word)] = px
            var parents = List[String]()
            for i in range(1, n + 1):
                if stutter(word, w, i):
                    var less = List[Int]()
                    for j in range(n + 1):
                        if j != i:
                            less.append(word[j])
                    var p = key(less)
                    if p in x[n - 1] and p not in parents:
                        parents.append(p)
                        s.edge(x[n - 1][p], y - DY, px, y, NODE, INK, 0.8, 5.0, "", 0.75)
            var seed = len(parents) == 0
            if seed:
                seeds.append(key(word))
            s.circle(px, y, NODE, ORANGE if seed else INK, 2.0 if seed else 1.2)
            s.label(px, y, key(word))
        x.append(at^)

    if len(seeds) != 4 or len(rows[GRAPHS - 1]) != 14:
        raise Error("the counts are not as the note says")
    var foot = TOP + DY * Float64(GRAPHS - 1) + 42
    s.text(centre, foot, "arrow: repeat one letter of the word", 12, INK)
    s.text(centre, foot + 20, "orange: seed, not a repeat of any node of the graph before", 12, ORANGE)
    save(s, "figures/compute/seeds.svg", width, height)
