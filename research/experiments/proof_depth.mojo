"""How deep the causal pasts of random walks can be traced
(docs/rule/proofs.md): one walk, timed stage by stage.

    mojo build -I mojo experiments/proof_depth.mojo -o build/proof_depth
    timeout 20 build/proof_depth <moves> <seed>

Run each walk under a time limit: the searches for paths are exhaustive, and a
few walks do not finish.
"""

from std.random import seed
from std.sys import argv
from std.time import perf_counter_ns

from unfolding.lazy import Walker
from unfolding.proofs import Proofs, random_choices


def main() raises:
    var args = argv()
    var moves = atol(args[1])
    seed(atol(args[2]))
    var start = perf_counter_ns()

    def ms() {imm start} -> Int:
        return Int(perf_counter_ns() - start) // 1_000_000

    var choices = random_choices(moves)
    print("walked", ms(), flush=True)
    var p = Proofs(Walker(), choices)
    var past = p.one()
    print("one", ms(), "graphs", len(p.walker.levels), "events", len(past), flush=True)
    var must = p.necessary(past)
    print("necessary", ms(), "in every past", len(must), flush=True)
    var pasts = p.pasts()
    print(
        "all", ms(), "pasts", pasts.count(), "nodes", len(pasts.families.nodes(pasts.root)),
        "open", len(pasts.may()), "atoms", len(p.level), flush=True,
    )
