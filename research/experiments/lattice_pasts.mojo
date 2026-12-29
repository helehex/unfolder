"""The causal pasts of a random walk in the unconstrained lattice, timed
(docs/rule/proofs.md). The walk is one of the standard rule.

    mojo build -I mojo experiments/lattice_pasts.mojo -o build/lattice_pasts
    timeout 10 build/lattice_pasts <moves> <seed>
"""

from std.random import seed
from std.sys import argv

from unfolding.free import Lattice
from unfolding.lazy import walk
from unfolding.zdd import Families


def main() raises:
    var args = argv()
    seed(atol(args[2]))
    var free = Lattice(walk(atol(args[1])))
    print("circuit events", free.events(), flush=True)
    var must = free.program.must(free.goals)
    print("must", len(must), flush=True)
    var families = Families()
    var root = free.program.family(free.goals, must, families)
    print("pasts", families.count(root), flush=True)
