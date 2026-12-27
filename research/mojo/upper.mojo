"""Proven upper bounds on the longest path from the root to each node of the main
block of G6 (history 0^w). The method is in unfolding/cuts.mojo.

    mojo run -I mojo mojo/upper.mojo certify [OUT]           the global bound
    mojo run -I mojo mojo/upper.mojo bounds                  re-derives every listed per-node bound
    mojo run -I mojo mojo/upper.mojo targets GOALS I N OUT   per-node bounds, slice I of N
    mojo run -I mojo mojo/upper.mojo branch GOALS OUT        with case splits, for stubborn nodes

Run from research/. It needs the HiGHS library (`mojo run tasks.mojo highs`).
GOALS lines are "node longest-length-found". OUT of certify defaults to
lengths/upper-global.txt.
"""

from std.sys import argv
from std.testing import assert_equal
from std.time import perf_counter_ns

from unfolding.certificate import T, Case, Certificate, Checker, Row, save_certificate
from unfolding.cuts import K, Bound, Model
from unfolding.histories import stationary
from unfolding.lengths import blocks


def checked(M: Model, block: List[Tuple[Int, Int]], target: Int, bound: Bound) raises -> Int:
    """Verify a certificate with the independent checker."""
    var checker = Checker(M.n, block, M.r)
    assert_equal(checker.check(target, K, bound.rows, Dict[Int, Int]()), bound.value)
    return bound.value


def read_goals(path: String, ids: Dict[String, Int]) raises -> List[Tuple[Int, Int]]:
    """The first two fields of every line: a node and a length."""
    var out = List[Tuple[Int, Int]]()
    with open(path, "r") as f:
        for line in f.read().split("\n"):
            var parts = line.split(" ")
            if len(parts) >= 2 and not line.startswith("#"):
                out.append((ids[String(parts[0])], atol(parts[1])))
    return out^


struct Targets(Movable):
    """Bounds for one end node after another, keeping the cuts found so far."""

    var model: Model
    var fresh: Bool

    def __init__(out self, n: Int, block: List[Tuple[Int, Int]], r: Int) raises:
        self.model = Model(n, block, r)
        self.fresh = True

    def bound(mut self, block: List[Tuple[Int, Int]], t: Int, goal: Int) raises -> Int:
        if len(self.model.rows) > 3000:
            self.model = Model(self.model.n, block, self.model.r)
            self.fresh = True
        if self.fresh:
            _ = self.model.bound(120)  # cuts valid for every target
            self.fresh = False
        self.model.set_target(t)
        return checked(self.model, block, t, self.model.bound(90, goal=goal))


def branch(n: Int, block: List[Tuple[Int, Int]], r: Int, t: Int, goal: Int, mut count: Int) raises -> Int:
    """The bound for end node t with case splits, until it is at most `goal`."""
    var M = Model(n, block, r)
    _ = M.bound(120)
    M.set_target(t)
    M.break_twins(t)
    var cases = List[Case]()
    var got = M.split(goal, perf_counter_ns() + 300 * 1_000_000_000, cases, 0, count)
    var checker = Checker(n, block, r)
    var fixed = Dict[Int, Int]()
    assert_equal(checker.check_tree(t, K, cases, got[1], fixed), got[0])
    return got[0]


def main() raises:
    var args = argv()
    var task = String(args[1]) if len(args) > 1 else String("")
    var words = List[String]()
    var built = stationary(6, words)
    var n = built[0].size()
    var r = built[1]
    var block = List[Tuple[Int, Int]]()
    for b in blocks(built[0], r):
        if len(b.edges) > len(block):
            block = b.edges.copy()
    var ids = Dict[String, Int]()
    for i in range(n):
        ids[words[i]] = i

    if task == "certify":
        var out = String(args[2]) if len(args) > 2 else String("lengths/upper-global.txt")
        var M = Model(n, block, r)
        var best = M.bound(1500)
        var u = checked(M, block, T, best)
        save_certificate(out, Certificate(K, r, u, block.copy(), best.rows.copy()), words)
        print("certified bound", u)
    elif task == "bounds":
        var lower = List[Int](length=n, fill=-1)
        for entry in read_goals("lengths/g6-stationary.txt", ids):
            lower[entry[0]] = entry[1]
        var recorded = read_goals("lengths/g6-stationary-node-bounds.txt", ids)
        var targets = Targets(n, block, r)
        var open = List[Tuple[Int, Int]]()
        var done = 0
        for entry in recorded:
            var t = entry[0]
            if targets.bound(block, t, lower[t] + 1) > entry[1]:
                open.append(entry)
            done += 1
            if done % 50 == 0:
                print(done, "of", len(recorded), "nodes,", len(open), "need case splits", flush=True)
        for entry in open:
            var count = 0
            var u = branch(n, block, r, entry[0], entry[1], count)
            assert_equal(u <= entry[1], True, "not re-derived: " + words[entry[0]])
            print(words[entry[0]], "certified", u, "with", count, "cases", flush=True)
        print("every one of the", len(recorded), "listed bounds is certified")
    elif task == "targets":
        var want = read_goals(String(args[2]), ids)
        # By node name.
        for i in range(1, len(want)):
            var k = i
            while k > 0 and words[want[k][0]] < words[want[k - 1][0]]:
                want.swap_elements(k, k - 1)
                k -= 1
        var targets = Targets(n, block, r)
        var out = String("")
        for i in range(atol(args[3]), len(want), atol(args[4])):
            var t = want[i][0]
            var w = want[i][1]
            var u = targets.bound(block, t, w + 1)
            var line = words[t] + " " + String(u) + " " + String(w) + " " + String(len(targets.model.rows))
            out += line + "\n"
            with open(String(args[5]), "w") as f:
                f.write(out)
            print(line, flush=True)
    elif task == "branch":
        var out = String("")
        for goal in read_goals(String(args[2]), ids):
            var count = 0
            var u = branch(n, block, r, goal[0], goal[1] + 1, count)
            var line = words[goal[0]] + " " + String(u) + " " + String(goal[1]) + " " + String(count)
            out += line + "\n"
            with open(String(args[3]), "w") as f:
                f.write(out)
            print(line, flush=True)
    else:
        raise Error("upper.mojo: certify, bounds, targets or branch")
