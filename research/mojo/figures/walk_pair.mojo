"""Two walks drawn over the total unfolding to label length 3, or over its causal
graph: the same labels, each edge pointing later, and from every node an arrow to
each node that lies over it (docs/causal.md)."""

from figures.scene import Scene, INK, BLUE, ORANGE
from figures.render import save
from figures.total_layout import layout
from unfolding.total import total_unfolding, list_text, time

comptime Label = List[Int]
comptime SHOWN = 4
"""Label lengths below this are drawn in full."""


def _same(a: Label, b: Label) -> Bool:
    return list_text(a) == list_text(b)


def draw_walk_pair(walks: List[List[Label]], path: String, causal: Bool = False) raises:
    """`walks[i][t]` is where walk i of two is after t steps."""
    var steps = len(walks[0]) - 1
    var shared = 0
    while shared <= steps and _same(walks[0][shared], walks[1][shared]):
        shared += 1
    var longest = 0
    var latest = 0
    for walk in walks:
        for label in walk:
            longest = max(longest, len(label))
            latest = max(latest, time(label))

    var levels = total_unfolding(SHOWN)
    for k in range(SHOWN):
        for word in levels[k].words:
            latest = max(latest, time(word))
    var tall = 62.0
    var top = 108.0
    var place = layout(levels, SHOWN, 80.0, 84.0, 100.0)

    # Past length 3 only the walks are drawn. Nodes of one walk that fall on one
    # spot, the same length and time, stand side by side.
    var slot = List[List[Int]]()
    var most = List[Int](length=longest + 1, fill=0)  # by length
    for walk in walks:
        var here = List[Int]()
        for t in range(steps + 1):
            var before = 0
            for u in range(t):
                if len(walk[u]) == len(walk[t]) and time(walk[u]) == time(walk[t]):
                    before += 1
            here.append(before)
            most[len(walk[t])] = max(most[len(walk[t])], before)
        slot.append(here^)
    var apart = 90.0
    var middle = List[Float64]()  # of each length
    var end = place.end
    for k in range(longest + 1):
        if k < SHOWN:
            middle.append(place.heads[k])
            continue
        var side = apart * Float64(most[k])
        middle.append(end + 60 + side)
        end += 210 + 2 * side
    var width = end + 90 if longest >= SHOWN else place.end + 100

    def at(i: Int, t: Int) raises {imm} -> Float64:
        ref w = walks[i][t]
        var k = len(w)
        if k < SHOWN:
            return place.x[k][levels[k].find(w)]
        var shift = apart * Float64(slot[i][t])
        return middle[k] + (-20.0 - shift if i == 0 else 20.0 + shift)

    def row(t: Int) {imm} -> Float64:
        return top + tall * Float64(t)

    var s = Scene()
    var foot = row(latest) + 34
    var over = String("causal graph") if causal else String("total unfolding")
    s.text(20, 26, String("Two walks of ", steps, " steps each on the ", over, ". Down is time."), 18, INK, "start", True)
    for t in range(latest + 1):
        s.line(52, row(t), width - 10, row(t), INK, 0.4, "1 5", 0.3)
        s.text(16, row(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(longest + 1):
        var x = middle[k]
        s.text(x, 62, String("length ", k), 13)
        s.text(x, 78, String("in G", k + 1), 11)

    # the background, faint; a jump, which adds an entry, is dashed
    var head = 5.0 if causal else 0.0
    for k in range(SHOWN):
        ref level = levels[k]
        for e in range(len(level.from_) if k + 1 < SHOWN else 0):
            var a = level.from_[e]
            var b = level.to[e]
            s.edge(place.x[k][a], row(time(level.words[a])), place.x[k + 1][b], row(time(levels[k + 1].words[b])), 4, INK, 0.8, head, "6 4", 0.35)
        for e in range(len(level.tail)):
            var a = level.tail[e]
            var b = level.head[e]
            if time(level.words[a]) > time(level.words[b]):
                swap(a, b)
            s.edge(place.x[k][a], row(time(level.words[a])), place.x[k][b], row(time(level.words[b])), 4, INK, 0.8, head, "", 0.35)
        # the causal graph's other arrows: a node is needed by what lies over it
        for b in range(levels[k + 1].size() if causal and k + 1 < SHOWN else 0):
            ref word = levels[k + 1].words[b]
            var under = word.copy()
            _ = under.pop()
            if time(word) > time(under) + 1:
                var a = level.find(under)
                s.edge(place.x[k][a], row(time(under)), place.x[k + 1][b], row(time(word)), 4, INK, 0.6, 4.0, "1 4", 0.3)
        for a in range(level.size()):
            var named = False
            for i in range(2):
                for t in range(shared, steps + 1):
                    named = named or _same(walks[i][t], level.words[a])
            s.circle(place.x[k][a], row(time(level.words[a])), 4, INK, 0.8)
            # the walks write their own names in colour
            if not named:
                s.text(place.x[k][a] + 6, row(time(level.words[a])) - 5, list_text(level.words[a]), 8, INK, "start")

    var colour: List[String] = [BLUE, ORANGE]
    for i in range(2):
        for t in range(steps):
            var off = (-2.5 if i == 0 else 2.5) if t + 1 < shared else 0.0
            var jump = len(walks[i][t + 1]) > len(walks[i][t])
            var back = time(walks[i][t + 1]) < time(walks[i][t])
            var dash = String("6 4") if jump else String("1.5 4" if causal and back else "")
            s.edge(
                at(i, t) + off, row(time(walks[i][t])), at(i, t + 1) + off, row(time(walks[i][t + 1])),
                6, colour[i], 2.4, 9.0, dash,
            )
    for i in range(2):
        for t in range(steps + 1):
            var both = t < shared
            if both and i == 1:
                continue
            ref label = walks[i][t]
            var x = at(i, t)
            var y = row(time(label))
            var c = String(INK) if both else colour[i]
            s.circle(x, y, 6, c, 2.6 if t == 0 else 2.0)
            if both:
                continue
            if i == 0:
                s.text(x - 8, y + 16, list_text(label), 11, c, "end", True)
            else:
                s.text(x + 8, y - 7, list_text(label), 11, c, "start", True)

    for i in range(2):
        var x = 20.0 + 190.0 * Float64(i)
        s.line(x, foot, x + 36, foot, colour[i], 2.4)
        s.text(x + 44, foot + 4, String("walk ", i + 1, ", ends at t = ", time(walks[i][steps])), 13, INK, "start")
    s.line(410, foot, 446, foot, INK, 2.0, "6 4")
    s.text(454, foot + 4, "dashed: a jump", 13, INK, "start")
    s.line(590, foot, 626, foot, INK, 0.8, "", 0.45)
    s.text(634, foot + 4, String("faint: the whole ", over, ", lengths 0 to 3"), 13, INK, "start")
    var note = String("A coloured arrow points the way the walk goes, not the way the edge was born: an arrow pointing up steps back in time.")
    if causal:
        note = String("Every arrow of the causal graph points down. A dotted coloured arrow pointing up is a walk step against one: no causal walk takes it.")
        s.line(20, foot + 62, 56, foot + 62, INK, 0.8, "1 4", 0.6)
        s.text(64, foot + 66, "faint dotted: a node is needed by a later node over it, more than one tick on", 13, INK, "start")
    s.text(20, foot + 26, note, 13, INK, "start")
    s.text(20, foot + 46, "Past length 3 only the walks are drawn, and columns there are not coordinates.", 13, INK, "start")
    save(s, path, Int(max(width, 860.0)), Int(foot + 82))
