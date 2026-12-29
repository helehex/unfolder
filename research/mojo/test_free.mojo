"""The unconstrained lattice (unfolding/free.mojo): distances in its graphs, past
cones, and its pasts against those of the walk's own rule.

    mojo run -I mojo mojo/test_free.mojo
"""

from std.random import seed
from std.testing import assert_equal, assert_true

from unfolding.free import Lattice, random_lattice_walk
from unfolding.horn import Program
from unfolding.lattice import distance
from unfolding.total import list_text
from unfolding.zdd import Families


def distances(walks: Int, moves: Int, levels: Int, radius: Int) raises:
    """`Lattice.has` rests on the distance in every graph, about any root, being
    `lattice.distance` of the depth words: compared with a breadth-first search."""
    var checked = 0
    for number in range(walks):
        seed(number)
        var lattice = Lattice(random_lattice_walk(moves))
        for k in range(1, min(levels, len(lattice.roots) - 1)):
            # the root of G_(k+2), a node of G_(k+1)
            var root = lattice.roots[k + 1].copy()
            _ = root.pop()
            var found = Dict[String, Bool]()
            found[list_text(root)] = True
            var shell: List[List[Int]] = [root.copy()]
            for d in range(radius + 1):
                var next = List[List[Int]]()
                for x in shell:
                    var here = List[Int]()
                    var there = List[Int]()
                    for i in range(k):
                        here.append(x[i] - lattice.roots[i + 1][i])
                        there.append(root[i] - lattice.roots[i + 1][i])
                    assert_equal(distance(there, here), d)
                    checked += 1
                    for y in lattice.closed(x):
                        var key = list_text(y)
                        if key not in found:
                            found[key] = True
                            next.append(y.copy())
                shell = next^
    assert_true(checked > 1000)
    print("distance from any root:", checked, "nodes agree with a search")


def without(program: Program, goals: List[Int], x: Int) -> Bool:
    """Whether every goal can still happen with atom x banned."""
    var can = List[Bool]()
    for a in range(len(program.clauses)):
        var any = False
        for body in program.clauses[a]:
            var all_ = True
            for b in body:
                all_ = all_ and can[b]
            any = any or all_
        can.append(any and a != x)
    var out = True
    for g in goals:
        out = out and can[g]
    return out


def pasts(moves: Int) raises:
    """Past cones give the events no derivation can avoid, and each listed past
    lets every move happen."""
    var done = 0
    for number in range(40):
        seed(number)
        var free = Lattice(random_lattice_walk(moves))
        ref program = free.program
        var must = program.must(free.goals)
        for x in range(len(program.clauses)):
            if program.counted[x]:
                assert_equal(x in must, not without(program, free.goals, x))
        var families = Families()
        var root = program.family(free.goals, must, families)
        assert_true(families.count(root) >= 1)
        for extra in families.sets(root, 20):
            var past = must.copy()
            for v in extra:
                past.append(len(program.clauses) - v)
            var can = List[Bool]()
            for a in range(len(program.clauses)):
                var any = False
                for body in program.clauses[a]:
                    var all_ = True
                    for b in body:
                        all_ = all_ and can[b]
                    any = any or all_
                can.append(any and (not program.counted[a] or a in past))
            for g in free.goals:
                assert_true(can[g])
            done += 1
    print("lattice walks of", moves, "moves: past cones and", done, "listed pasts check out")


def main() raises:
    distances(40, 24, 5, 4)
    pasts(9)
