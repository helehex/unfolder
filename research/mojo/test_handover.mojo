"""What a jump hands to the new clock (docs/rule/causal.md, "What a graph
remembers of its jump"), every history to G5."""

from unfolding.handover import (
    Handover, Causes, merged_sizes, RESET, KEPT, DEPTH, PAST,
)


def check(name: String, rule: Handover, sizes: List[Int], level: Int, later: Int) raises:
    var causes = Causes()
    var got = merged_sizes(rule, 5, causes)
    var same = len(got) == len(sizes)
    for i in range(min(len(got), len(sizes))):
        same = same and got[i] == sizes[i]
    if not same or causes.level != level or causes.later != later:
        raise Error("FAIL " + name)


def main() raises:
    check("reset", Handover(RESET, 0), [1, 2, 6, 30, 278], 846, 592)
    # a cost renames the nodes, and from cost 1 every cause reads earlier
    check("cost 0", Handover(KEPT, 0), [1, 2, 7, 39, 386], 319, 0)
    check("cost 1", Handover(KEPT, 1), [1, 2, 7, 39, 386], 0, 0)
    check("cost 2", Handover(KEPT, 2), [1, 2, 7, 39, 386], 0, 0)
    check("depth", Handover(DEPTH, 0), [1, 2, 7, 39, 398], 607, 450)
    check("whole past", Handover(PAST, 0), [1, 2, 10, 126, 5948], 846, 592)
    print("handovers: ok")
