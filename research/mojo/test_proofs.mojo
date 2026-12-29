"""Checks unfolding/proofs.mojo against unfolding/causal.mojo, which builds every graph
whole: the same causal pasts for every walk to G5, and the same numbers of walks
with two to G6 (check_pasts.mojo, check_birth_lines.mojo).

    mojo run -I mojo mojo/test_proofs.mojo
"""

from std.random import seed
from std.testing import assert_equal, assert_true

from unfolding.causal import Causal
from unfolding.lazy import Walker
from unfolding.proofs import Proofs, random_choices
from unfolding.total import list_text


def every_walk(top: Int, limit: Int) raises -> List[List[Int]]:
    """The walks of at most `limit` moves on no graph past G_top, as choices."""
    var out = List[List[Int]]()
    var walkers: List[Walker] = [Walker()]
    var taken = List[List[Int]]()
    taken.append(List[Int]())
    while walkers:
        var w = walkers.pop()
        var choices = taken.pop()
        out.append(choices.copy())
        if len(choices) == limit:
            continue
        var open = w.moves()
        # the walk is along G_n, recording in G_(n+1); the last choice jumps
        var jump = not w.path or len(w.levels) + 1 < top
        for i in range(len(open) + Int(jump)):
            var next = w.copy()
            next.take(open, i)
            var more = choices.copy()
            more.append(i)
            walkers.append(next^)
            taken.append(more^)
    return out^


def key(q: Causal, e: Int) raises -> String:
    ref ev = q.events[e]
    if ev.jump:
        return String("J", ev.level)
    ref t = q.graphs[ev.graph].times
    return list_text(t[ev.tail]) + list_text(t[ev.head])


def mine(p: Proofs, x: Int) raises -> String:
    return String("J", p.level[x] + 1) if p.jump(x) else p.name(x)


def sorted_names(var names: List[String]) raises -> String:
    sort(names)
    var out = String()
    for n in names:
        out += n + " "
    return out^


def walk_labels(choices: List[Int]) raises -> List[List[Int]]:
    var w = Walker()
    var out: List[List[Int]] = [w.label()]
    for i in choices:
        var open = w.moves()
        w.take(open, i)
        out.append(w.label())
    return out^


def against_library() raises:
    """Every walk to G5: its one causal past, what is necessary, one past."""
    var q = Causal()
    var walks = every_walk(5, 1000)
    var makings = List[List[List[Int]]]()
    var events = 0
    for choices in walks:
        var taken = q.follow(walk_labels(choices))
        if len(q.events) != events:
            events = len(q.events)
            makings = q.makings()
        var theirs = q.grounded(q.enabling(taken, makings))
        assert_equal(len(theirs), 1)
        var names = List[String]()
        for e in theirs[0]:
            names.append(key(q, e))
        var expected = sorted_names(names^)

        var p = Proofs(Walker(), choices)
        var complete = True
        var sets = p.all(complete)
        assert_true(complete)
        assert_equal(len(sets), 1)
        var past = p.one()
        for set in [sets[0].copy(), past.copy(), p.necessary(past)]:
            var got = List[String]()
            for x in set:
                got.append(mine(p, x))
            assert_equal(sorted_names(got^), expected)
    assert_equal(len(walks), 11405)
    print("to G5:", len(walks), "walks, one causal past each, the library's")


def two_pasts(lifts: Bool, moves: Int, expected: Int) raises:
    """To G6: no walk shorter than `moves` has two causal pasts (lifts) or two
    minimal enablings (not), and `expected` walks of that length have. Every
    past of each walk is checked: minimal, with the necessary atoms exactly
    those all of them share."""
    var two = List[Int](length=moves + 1, fill=0)
    for choices in every_walk(6, moves):
        var p = Proofs(Walker(), choices, lifts)
        var complete = True
        var sets = p.all(complete)
        assert_true(complete)
        if len(sets) < 2:
            continue
        two[len(choices)] += 1
        var past = p.one()
        var found = False
        var shared = List[String]()
        for x in sets[0]:
            var every = True
            for set in sets:
                every = every and x in set
            if every:
                shared.append(mine(p, x))
        for set in sets:
            var same = len(set) == len(past)
            for x in past:
                same = same and x in set
            found = found or same
        assert_true(found)
        var must = List[String]()
        for x in p.necessary(past):
            must.append(mine(p, x))
        assert_equal(sorted_names(must^), sorted_names(shared^))
    for n in range(moves):
        assert_equal(two[n], 0)
    if expected:
        assert_equal(two[moves], expected)
    assert_true(two[moves] > 0)
    print("to G6:", two[moves], "walks of", moves, "moves have two", "causal pasts" if lifts else "minimal enablings")


def deep(moves: Int, number: Int) raises:
    """A walk far past what the library builds: the one past proves every move,
    and no event can be left out of it."""
    seed(number)
    var p = Proofs(Walker(), random_choices(moves))
    var past = p.one()
    _ = p.proof(past)  # raises unless every event has a clause inside
    for x in past:
        if x in p.moves:
            continue
        var kept = p._closure(past, x)
        var whole = True
        for m in p.moves:
            whole = whole and m in kept
        assert_true(not whole)
    print("a walk of", moves, "moves to G" + String(len(p.walker.levels)) + ": its past of", len(past), "events is minimal")


def main() raises:
    against_library()
    two_pasts(True, 9, 16)
    two_pasts(False, 10, 0)
    deep(30, 4)
    deep(80, 1)
