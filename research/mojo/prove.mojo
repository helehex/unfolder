"""The causal proof of a random walk (docs/rule/proofs.md):
every open move equally likely, then one causal past, each event with the clause
that allows it, and which events every past needs.

    mojo run -I mojo mojo/prove.mojo [moves seed [all]]

With `all`, every causal past is counted too, and a few are listed.
"""

from std.random import seed
from std.sys import argv

from unfolding.lazy import Walker
from unfolding.proofs import Proofs, random_choices

comptime SHOWN = 10


def main() raises:
    var args = argv()
    var moves = atol(args[1]) if len(args) > 2 else 12
    seed(atol(args[2]) if len(args) > 2 else 1)
    var p = Proofs(Walker(), random_choices(moves))
    var past = p.one()
    var must = p.necessary(past)
    var proof = p.proof(past)

    var number = Dict[Int, Int]()
    for i in range(len(past)):
        number[past[i]] = i
    print("A walk of", moves, "moves: one causal past of", len(past), "events,", len(must), "in every past.")
    print("event: time, graph, what happens <- the events that allow it")
    for i in range(len(past)):
        var x = past[i]
        var line = String(i, ": t=", p.time(x), " G", p.level[x] + 1, " ", p.name(x), " <-")
        var from_ = proof[i].copy()
        var sorted_ = List[Int]()
        for y in from_:
            sorted_.append(number[y])
        sort(sorted_)
        for n in sorted_:
            line += String(" ", n)
        for m in range(len(p.moves)):
            if p.moves[m] == x and m:
                line += String("   [move ", m, "]")
        if x not in must:
            line += "   [some pasts only]"
        print(line)

    if len(args) > 3 and args[3] == "all":
        var pasts = p.pasts()
        print(
            pasts.count(), "causal pasts, stored in",
            len(pasts.families.nodes(pasts.root)), "diagram nodes;",
            len(pasts.may()), "events are in some and not all. The first few, by",
            "what they add to the events in every past:",
        )
        for extra in pasts.families.sets(pasts.root, SHOWN):
            var line = String(len(extra), " events:")
            for v in extra:
                line += " " + p.name(v & 0xFFFFFFFF)
            print(line)
