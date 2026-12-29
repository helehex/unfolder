"""Random walks of the total unfolding (docs/rule/total-unfolding.md): the walker that
builds no graph, the exact counts and uniform walks, and the merge cut in time.

Run: mojo run -I mojo mojo/test_sample.mojo
"""

from std.bit import pop_count
from std.random import seed

from unfolding.graph import Graph, unfold
from unfolding.lazy import Walker, walk
from unfolding.merged import merged_to, by_rule, mask, Search
from unfolding.sample import Ball, Counter, sample_walk
from unfolding.total import total_unfolding, list_text, time


def check(ok: Bool, what: String) raises:
    if not ok:
        raise Error("failed: " + what)


def against_built_graphs(walks: Int, steps: Int) raises:
    """Every move of a walk, and every move it had open, in the graphs themselves."""
    var checked = 0
    for _ in range(walks):
        var w = Walker()
        var g = Graph(1)
        var labels: List[List[Int]] = [List[Int]()]
        var path = List[Int]()  # the walk's path on g
        var from_ = 0  # the time the walk stood at path[0]
        var repeated = False
        for t in range(1, steps + 1):
            var open = w.moves()
            var real = 0
            if path and not repeated:
                real = len(g.adj[path[len(path) - 1]]) + 1
            check(real == len(open), "as many open moves as the built graph has")
            var i = len(open) - (checked % (len(open) + 1))
            if i == len(open) and path and len(labels[0]) == 4:
                break  # G6 is as far as building goes here
            w.take(open, i)
            var label = w.label()
            check(time(label) == t, "every move takes one tick, so none goes up")
            _ = label.pop()
            var to = -1
            if i < len(open):
                var at = path[len(path) - 1]
                for y in g.adj[at] + [at]:
                    if mask(labels[y]) == mask(label):
                        to = y
                check(to >= 0, "a step is a stay or an edge")
                repeated = to in path
                path.append(to)
            else:
                if path:
                    var at = path[len(path) - 1]
                    var up = unfold(g, path[0])
                    var next = List[List[Int]]()
                    for x in range(len(up.depth)):
                        var word = labels[up.vertex[x]].copy()
                        word.append(from_ + up.depth[x])
                        next.append(word^)
                    for x in range(len(up.depth)):
                        if up.vertex[x] == at and up.depth[x] == len(path) - 1:
                            to = x
                    g = up.graph.copy()
                    labels = next^
                else:
                    to = 0
                check(to >= 0 and mask(labels[to]) == mask(label), "a jump keeps its place")
                path = [to]
                from_ = t
                repeated = False
            checked += 1
    print("walker: agrees with built graphs on", checked, "moves")


def every_walk(mut choices: List[Int], steps: Int) raises -> Int:
    """Counts the walks that begin with these moves, by trying every one."""
    if len(choices) == steps:
        return 1
    var w = Walker()
    for i in choices:
        var open = w.moves()
        w.take(open, i)
    var total = 0
    for i in range(len(w.moves()) + 1):
        choices.append(i)
        total += every_walk(choices, steps)
        _ = choices.pop()
    return total


def every_move(mut choices: List[Int], levels: Int, mut moves: Dict[String, Bool]) raises:
    """The moves of every walk that begins with these, on the graphs before
    G_levels: each as the labels of its two ends."""
    var w = Walker()
    for i in choices:
        var open = w.moves()
        w.take(open, i)
    var here = w.label()
    var open = w.moves()
    for i in range(len(open) + 1):
        if i == len(open) and len(here) == levels - 1:
            continue
        var next = Walker()
        for j in choices:
            var o = next.moves()
            next.take(o, j)
        var o = next.moves()
        next.take(o, i)
        moves[String(mask(here), " ", mask(next.label()))] = True
        choices.append(i)
        every_move(choices, levels, moves)
        _ = choices.pop()


def merged_walks() raises:
    """The walks, merged by label, are the total unfolding and no more."""
    var moves = Dict[String, Bool]()
    var choices = List[Int]()
    every_move(choices, 4, moves)
    var total = total_unfolding(4)
    var arrows = 0
    for k in range(4):
        ref level = total[k]
        for e in range(len(level.tail)):
            var a = mask(level.words[level.tail[e]])
            var b = mask(level.words[level.head[e]])
            if time(level.words[level.tail[e]]) > time(level.words[level.head[e]]):
                a, b = b, a
            check(String(a, " ", b) in moves, "some walk takes every edge")
            arrows += 1
        for e in range(len(level.from_) if k < 3 else 0):
            var a = mask(level.words[level.from_[e]])
            var b = mask(total[k + 1].words[level.to[e]])
            check(String(a, " ", b) in moves, "some walk takes every jump")
            arrows += 1
    check(arrows == len(moves), "and no walk takes anything else")
    print("merged walks: the", arrows, "arrows of the total unfolding to G4")


def counts_and_uniform() raises:
    var c = Counter()
    # the first move is the jump onto G_1, where the counter starts
    for n in range(1, 11):
        var choices = List[Int]()
        var every = every_walk(choices, n)
        check(c.count(Ball(), n - 1) == every, "exact count of walks")
    # also found by trying every walk, which takes a few seconds
    check(c.count(Ball(), 11) == 1140881, "1140881 walks of 12 steps")
    var seen = Dict[String, Int]()
    for _ in range(11000):
        var key = String("")
        for label in sample_walk(c, 4):
            key += list_text(label)
        seen[key] = seen.get(key, 0) + 1
    check(len(seen) == 11, "all 11 walks of 4 steps")
    for entry in seen.items():
        check(850 < entry.value and entry.value < 1150, "each about as often")
    print("counts: match every walk to 10 steps and 12; uniform walks are even")


def cut_in_time() raises:
    var by_length = total_unfolding(4)
    var g = merged_to(10)  # labels of length 3 end by time 10
    var labels = 0
    for k in range(4):
        ref level = by_length[k]
        for word in level.words:
            check(mask(word) == 0 or len(g.near[mask(word)]) > 0, "a label")
            labels += 1
        for e in range(len(level.tail)):
            check(mask(level.words[level.head[e]]) in g.near[mask(level.words[level.tail[e]])], "an arrow")
        for e in range(len(level.from_) if k < 3 else 0):
            check(mask(by_length[k + 1].words[level.to[e]]) in g.near[mask(level.words[level.from_[e]])], "a jump")
    var short = 0
    for m in range(len(g.near)):
        var entries = 0
        for t in range(1, 11):
            entries += (m >> t) & 1
        if entries <= 3 and (m == 0 or len(g.near[m]) > 0):
            short += 1
    check(short == labels and labels == 49, "1 + 2 + 7 + 39 labels, and no others")

    var small = merged_to(12)
    var large = merged_to(14)
    var rule = by_rule(14)
    var on_small = Search(small)
    var on_large = Search(large)
    var on_rule = Search(rule)
    var off = 0
    seed(5)
    for _ in range(300):
        var a = walk(12)
        var b = walk(12)
        for t in range(13):
            var d = on_small.distance(small, mask(a[t]), mask(b[t]))
            check(d == on_large.distance(large, mask(a[t]), mask(b[t])), "a later cut gives no shortcut")
            off += 1 if d != on_rule.distance(rule, mask(a[t]), mask(b[t])) else 0
            check(d >= abs(len(a[t]) - len(b[t])) and d >= abs(time(a[t]) - time(b[t])), "no shorter than the gaps")
            check(d % 2 == 0, "even")
    check(off <= 2, "the rule's distances are very nearly right")
    print("rule:", off, "of", 300 * 13, "distances differ")
    print("cut in time: matches the total unfolding to length 3; distances hold up")


def steps_are_space(T: Int) raises:
    """A node of time t whose label has t - x entries is 2x edges from
    [1, .., t] in the merge (docs/rule/total-unfolding.md, "Steps as space")."""
    var g = merged_to(T)
    var search = Search(g)
    var rest = 0
    var nodes = 0
    for t in range(1, T + 1):
        rest |= 1 << t
        for m in range(1 << t, 1 << (t + 1)):
            if g.near[m]:
                nodes += 1
                check(search.distance(g, rest, m) == 2 * (t - pop_count(m)), "distance from rest")
    print("steps as space:", nodes, "nodes to time", T, "are twice their steps from rest")


def main() raises:
    seed(2)
    against_built_graphs(60, 14)
    merged_walks()
    counts_and_uniform()
    cut_in_time()
    steps_are_space(12)
