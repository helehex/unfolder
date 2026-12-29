"""Structure of the longest-path table of G6 of 0^w (docs/paths/window.md).

    mojo run -I mojo mojo/core_pendant.mojo      (from research/)

Builds G5 and G6, reads lengths/g6-stationary.txt, and prints
1. the 2-connected core and the pendant components of G5 and G6;
2. whether l(v) = l(c) + p(v) outside the core (c the attachment, p the longest
   path from c to v inside the component);
3. how many nodes of G6 have l(v) equal to the mode of their column and parity;
4. the upper bound for the size of the next graph from l and the distances.
"""

from std.testing import assert_equal

from unfolding.graph import Graph, path_lengths, unfold
from unfolding.histories import stationary
from unfolding.lengths import blocks, exact_lengths


@fieldwise_init
struct Core(Movable):
    var inside: List[Bool]
    var size: Int
    var components: List[List[Int]]
    """The components of the graph without the core."""
    var attach: List[Int]
    """The one core node each component hangs from."""


def core_and_pendants(g: Graph) raises -> Core:
    var inside = List[Bool](length=g.size(), fill=False)
    var best = List[Int]()
    for b in blocks(g, 0):
        if len(b.vertices) > len(best):
            best = b.vertices.copy()
    for v in best:
        inside[v] = True
    var seen = inside.copy()
    var components = List[List[Int]]()
    var attach = List[Int]()
    for start in range(g.size()):
        if seen[start]:
            continue
        seen[start] = True
        var part: List[Int] = [start]
        var hook = -1
        var at = 0
        while at < len(part):
            for w in g.adj[part[at]]:
                if inside[w]:
                    assert_equal(hook < 0 or hook == w, True, "a component with two attachments")
                    hook = w
                elif not seen[w]:
                    seen[w] = True
                    part.append(w)
            at += 1
        components.append(part^)
        attach.append(hook)
    return Core(inside^, len(best), components^, attach^)


def census(components: List[List[Int]]) -> String:
    """How many components there are of each size."""
    var out = String("")
    for size in range(1, 100):
        var count = 0
        for part in components:
            count += 1 if len(part) == size else 0
        if count:
            out += " " + String(count) + " of size " + String(size) + ";"
    return out^


def _longest(g: Graph, part: List[Bool], x: Int, goal: Int, d: Int, mut used: List[Bool], mut best: Int):
    if x == goal:
        best = max(best, d)
    for y in g.adj[x]:
        if part[y] and not used[y]:
            used[y] = True
            _longest(g, part, y, goal, d + 1, used, best)
            used[y] = False


def add(mut tally: Dict[Int, Int], key: Int) raises:
    tally[key] = tally.get(key, 0) + 1


def show(tally: Dict[Int, Int]) raises -> String:
    var keys = List[Int]()
    for k in tally.keys():
        keys.append(k)
    sort(keys)
    var out = String("")
    for k in keys:
        out += " " + String(k) + ": " + String(tally[k]) + ";"
    return out^


def span(values: List[Int], inside: List[Bool]) -> String:
    var low = 1 << 30
    var high = 0
    for v in range(1, len(values)):
        if inside[v]:
            low = min(low, values[v])
            high = max(high, values[v])
    return String(low) + ".." + String(high)


def main() raises:
    var words5 = List[String]()
    var five = stationary(5, words5)
    ref g5 = five[0]
    var words6 = List[String]()
    var six = stationary(6, words6)
    ref g6 = six[0]

    var D5 = path_lengths(g5, 0)
    var ell5 = Dict[String, Int]()
    var e5 = Dict[String, Int]()
    var d5 = List[Int]()
    for v in range(g5.size()):
        var low = -1
        var high = -1
        for d in range(g5.size()):
            if D5[v][d]:
                if low < 0:
                    low = d
                high = d
        ell5[words5[v]] = high
        e5[words5[v]] = low
        d5.append(high)

    var table = Dict[String, Int]()
    with open("lengths/g6-stationary.txt", "r") as f:
        for line in f.read().split("\n"):
            if line and not line.startswith("#"):
                var parts = line.split(" ")
                table[String(parts[0])] = atol(parts[1])
    var l6 = List[Int]()
    for v in range(g6.size()):
        l6.append(table[words6[v]])

    print("1. core and pendants")
    var c5 = core_and_pendants(g5)
    var top5 = 0
    for l in d5:
        top5 = max(top5, l)
    print("  G5:", g5.size(), "nodes, core", c5.size, ", pendant components:" + census(c5.components), "core l", span(d5, c5.inside), ", l_max", top5)
    var c6 = core_and_pendants(g6)
    var top6 = 0
    for l in l6:
        top6 = max(top6, l)
    print("  G6:", g6.size(), "nodes, core", c6.size, ", pendant components:" + census(c6.components), "core l", span(l6, c6.inside), ", l_max", top6)

    print("2. l(v) = l(c) + p(v) outside the core, G6")
    var offsets = Dict[Int, Int]()
    var total = 0
    var used = List[Bool](length=g6.size(), fill=False)
    for i in range(len(c6.components)):
        var c = c6.attach[i]
        var part = List[Bool](length=g6.size(), fill=False)
        for v in c6.components[i]:
            part[v] = True
        for v in c6.components[i]:
            var best = -1
            used[c] = True
            _longest(g6, part, c, v, 0, used, best)
            used[c] = False
            add(offsets, l6[v] - l6[c] - best)
            total += 1
    print("  l(v) - l(c) - p(v):" + show(offsets), "over", total, "nodes")

    print("3. columns of G6: l(u, d) against the mode of its column and parity")
    var columns = Dict[String, Dict[Int, Int]]()
    for entry in table.items():
        var word = entry.key
        var cut = word.rfind(".").value()
        var p = String(word[byte = :cut])
        if p not in columns:
            columns[p] = Dict[Int, Int]()
        columns[p][atol(String(word[byte = cut + 1 :]))] = entry.value
    var far = Dict[String, Int]()
    var nodes = 0
    var equal = 0
    var differences = Dict[Int, Int]()
    for column in columns.items():
        var p = column.key
        var mode: List[Int] = [0, 0]
        for parity in range(2):
            var tally = Dict[Int, Int]()
            for entry in column.value.items():
                if entry.key % 2 == parity:
                    add(tally, entry.value)
            var most = 0
            for t in tally.items():
                # Among equally common values, the one met first.
                if t.value > most:
                    most = t.value
                    mode[parity] = t.key
        add(differences, mode[0] - mode[1])
        for entry in column.value.items():
            var d = entry.key
            nodes += 1
            if entry.value == mode[d % 2]:
                equal += 1
            else:
                var above = d - e5[p]
                var below = ell5[p] + 1 - d
                if above > 1 and below > 3:
                    var key = "(" + String(above) + ", " + String(below) + ")"
                    far[key] = far.get(key, 0) + 1
    print(" ", equal, "of", nodes, "nodes equal their column's mode; mode(even) - mode(odd) per column:" + show(differences))
    var listed = String("")
    for entry in far.items():
        listed += " " + entry.key + ": " + String(entry.value) + ";"
    print("  exceptions more than 1 above the bottom and 3 below the top (d - e, l5 + 1 - d):" + listed)

    print("4. upper bound for the next size: sum over u of max l(N[u]) - min e(N[u]) + 1, plus the origin")
    for steps in range(3, 6):
        var words = List[String]()
        var built = stationary(steps, words)
        ref g = built[0]
        var D = path_lengths(g, 0)
        var bound = 1
        for u in range(g.size()):
            var low = 1 << 30
            var high = 0
            var near = g.adj[u].copy()
            near.append(u)
            for w in near:
                for d in range(g.size()):
                    if D[w][d]:
                        low = min(low, d)
                        high = max(high, d)
            bound += high - low + 1
        var actual = unfold(g, 0).graph.size()
        print("  G" + String(steps) + " -> G" + String(steps + 1) + ": bound", bound, ", actual", actual)
