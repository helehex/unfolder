"""One random walk, timed one way: the causes its pasts share, by derivation or
from past cones, or its pasts in the unconstrained lattice (docs/rule/proofs.md).

    mojo build -I mojo experiments/cones.mojo -o build/cones
    timeout 10 build/cones <moves> <seed> derive|cones|lattice
"""

from std.random import seed
from std.sys import argv
from std.time import perf_counter_ns

from unfolding.free import Lattice
from unfolding.lazy import Walker
from unfolding.proofs import Proofs, random_choices
from unfolding.zdd import Families


def main() raises:
    var args = argv()
    var moves = atol(args[1])
    seed(atol(args[2]))
    var choices = random_choices(moves)
    var walker = Walker()
    var labels: List[List[Int]] = [walker.label()]
    for i in choices:
        var open = walker.moves()
        walker.take(open, i)
        labels.append(walker.label())

    var start = perf_counter_ns()

    def us() {imm start} -> Int:
        return Int(perf_counter_ns() - start) // 1000

    if args[3] == "derive":
        var p = Proofs(Walker(), choices)
        var past = p.one()
        print("must", len(p.necessary(past)), "events", len(past), "us", us())
    elif args[3] == "cones":
        var p = Proofs(Walker(), choices)
        var goals = List[Int]()
        var built = p.circuit(goals)
        print("must", len(built[0].must(goals)), "atoms", len(built[0].clauses), "us", us())
    else:
        var free = Lattice(labels)
        print("circuit events", free.events(), "us", us(), flush=True)
        var must = free.program.must(free.goals)
        print("must", len(must), "us", us(), flush=True)
        var families = Families()
        var root = free.program.family(free.goals, must, families)
        print("pasts", families.count(root), "us", us(), flush=True)
