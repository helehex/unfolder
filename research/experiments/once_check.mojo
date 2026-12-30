"""A second, plain implementation of the rules of once_rules.mojo, to check it.

It shares no code with it. A stretch is allowed or not by looking at all of it
afresh, and every graph is built from all the allowed stretches. Also reads
Max's example walks of 2026-12-29 (docs/other-rules/repeat-rules.md, section 8).

Run from research/:

    mojo run -I mojo experiments/once_check.mojo [moves]
"""

from std.sys import argv

comptime Adj = List[List[Int]]


def pattern(seq: List[Int], i: Int, j: Int) -> String:
    var names = List[Int]()
    var out = String("")
    for k in range(i, j + 1):
        if seq[k] not in names:
            names.append(seq[k])
        for a in range(len(names)):
            if names[a] == seq[k]:
                out += String(a, ".")
    return out


def uses(rule: Int, seq: List[Int]) -> List[String]:
    """What the returns of a stretch use up."""
    var out = List[String]()
    for j in range(len(seq)):
        for i in range(j):
            if seq[i] != seq[j]:
                continue
            if rule == 1:
                out.append(String(i, " ", j - i))
            elif rule == 4:
                out.append(pattern(seq, i, j))
            else:
                out.append(String(j - i))
    return out^


def allowed(rule: Int, seq: List[Int], spent: List[String]) -> Bool:
    var found = List[String]()
    var returns = 0
    for j in range(len(seq)):
        for i in range(j):
            if seq[i] == seq[j]:
                returns += 1
                # up to the lasso rules, the only return is the last step
                if rule <= 2 and j != len(seq) - 1:
                    return False
    if rule <= 2 and returns > 1:
        return False
    if rule == 0:
        return True
    for use in uses(rule, seq):
        if use in spent or use in found:
            return False
        found.append(use)
    return True


def grow(rule: Int, g: Adj, spent: List[String], mut seq: List[Int], mut all: List[List[Int]], bound: Int):
    all.append(seq.copy())
    if len(seq) > bound:
        return
    var v = seq[len(seq) - 1]
    var next = g[v].copy()
    next.append(v)
    for w in next:
        seq.append(w)
        if allowed(rule, seq, spent):
            grow(rule, g, spent, seq, all, bound)
        _ = seq.pop()


def above(rule: Int, g: Adj, entry: List[String], seq: List[Int], bound: Int, mut y: Int) raises -> Adj:
    """U(g, seq[0], entry) from all the allowed stretches, merged by (end, length),
    and the node y of it where the walk that has come along seq stands."""
    var start: List[Int] = [seq[0]]
    var all = List[List[Int]]()
    grow(rule, g, entry, start, all, bound)
    var at = Dict[String, Int]()
    var h = Adj()
    for s in all:
        var key = String(s[len(s) - 1], " ", len(s))
        if key not in at:
            at[key] = len(h)
            h.append(List[Int]())
        if len(s) > 1:
            var back = at[String(s[len(s) - 2], " ", len(s) - 1)]
            var here = at[key]
            if here not in h[back]:
                h[back].append(here)
                h[here].append(back)
    y = at[String(seq[len(seq) - 1], " ", len(seq))]
    return h^


def count(
    rule: Int, g: Adj, entry: List[String], seq: List[Int], spent: List[String],
    moves: Int, mut total: List[Int], t: Int,
) raises:
    """Adds the walks that continue one of t moves whose stretch on g is seq."""
    total[t] += 1
    if t == moves:
        return
    var v = seq[len(seq) - 1]
    var next = g[v].copy()
    next.append(v)
    for w in next:
        var longer = seq.copy()
        longer.append(w)
        if not allowed(rule, longer, entry):
            continue
        var now = entry.copy()
        for use in uses(rule, longer):
            now.append(use)
        count(rule, g, entry, longer, now, moves, total, t + 1)
    # the jump
    var at = -1
    var h = above(rule, g, entry, seq, len(seq) - 1 + moves - t - 1, at)
    var y: List[Int] = [at]
    # two copies: Mojo 1.3.0 crashes compiling this call with `spent` passed twice
    var before = spent.copy()
    var after = spent.copy()
    count(rule, h, before, y, after, moves, total, t + 1)


def main() raises:
    var args = argv()
    var moves = Int(String(args[1])) if len(args) > 1 else 9
    var names: List[String] = [
        "standard", "shapes, whole", "lengths, whole", "lengths, pieces", "shapes, pieces"
    ]
    for rule in range(5):
        var total = List[Int](length=moves + 1, fill=0)
        total[0] = 1
        var g: Adj = [List[Int]()]
        var seq: List[Int] = [0]
        var none = List[String]()
        count(rule, g, none, seq, none, moves, total, 1)
        var line = String(names[rule], ":")
        for t in range(moves + 1):
            line += String(" ", total[t])
        print(line, flush=True)

    # Max's walks as parents, one list a graph walked: G1's one node is 0, and
    # [01], [02] of G2 are 1, 2 in the walk on G2 (0, 0 in the walk on G1).
    print("Max's examples (satisfied under each of the four rules):")
    var examples: List[String] = [
        "0|1 1",
        "0|1 2 2",
        "0|1 2 1",
        "0 0|2 2",
        "0 0|2 1 2",
        "0 0|2 1 1",
        "0 0|2 1 2 1",
    ]
    for e in range(len(examples)):
        var line = String("  ", e + 1, ":")
        for rule in range(1, 5):
            var spent = List[String]()
            var ok = True
            for part in examples[e].split("|"):
                var stretch = List[Int]()
                for name in part.split(" "):
                    stretch.append(Int(String(name)))
                if not allowed(rule, stretch, spent):
                    ok = False
                    break
                for use in uses(rule, stretch):
                    spent.append(use)
            line += String("  ", names[rule], " ", "yes" if ok else "no", ";")
        print(line)
