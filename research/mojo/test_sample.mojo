"""Random walks of the total unfolding (docs/total-unfolding.md): the walker that
builds no graph, the exact counts and uniform walks, and the merge cut in time.

Run: mojo run -I mojo mojo/test_sample.mojo
"""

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
        var at = 0
        var used: List[Int] = [0]
        for _ in range(steps):
            # G6 is as far as building goes here
            if len(labels[at]) == 5:
                break
            var open = w.moves()
            var here = w.v
            var real = 0
            for y in g.adj[at]:
                if y not in used:
                    real += 1
            check(real == len(open), "as many open moves as the built graph has")
            w.take(open, len(open) - (checked % (len(open) + 1)))
            var label = w.label()
            if len(label) > len(labels[at]):
                var up = unfold(g, at)
                var next = List[List[Int]]()
                for x in range(len(up.depth)):
                    var word = labels[up.vertex[x]].copy()
                    word.append(time(labels[at]) + 1 + up.depth[x])
                    next.append(word^)
                g = up.graph.copy()
                labels = next^
                at = 0
                used = [0]
            else:
                var to = -1
                for y in g.adj[at]:
                    if mask(labels[y]) == mask(label):
                        to = y
                check(to >= 0 and to not in used and w.v != here, "a step is an edge to a new node")
                at = to
                used.append(to)
            check(mask(labels[at]) == mask(label), "the same label")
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


def counts_and_uniform() raises:
    var c = Counter()
    for n in range(1, 10):
        var choices = List[Int]()
        check(c.count(Ball(), n) == every_walk(choices, n), "exact count of walks")
    # also found by trying every walk, which takes minutes
    check(c.count(Ball(), 12) == 2153294, "2153294 walks of 12 steps")
    var seen = Dict[String, Int]()
    for _ in range(11000):
        var key = String("")
        for label in sample_walk(c, 4):
            key += list_text(label)
        seen[key] = seen.get(key, 0) + 1
    check(len(seen) == 11, "all 11 walks of 4 steps")
    for entry in seen.items():
        check(850 < entry.value and entry.value < 1150, "each about as often")
    print("counts: match every walk to 9 steps and 12; uniform walks are even")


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


def main() raises:
    seed(2)
    against_built_graphs(60, 14)
    counts_and_uniform()
    cut_in_time()
