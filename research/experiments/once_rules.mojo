"""Counts the walks and graphs of the once-per-pattern rules (unfolding/once.mojo).

Run from research/:

    mojo run -I mojo experiments/once_rules.mojo [moves]
"""

from std.sys import argv
from std.time import perf_counter_ns

from unfolding.once import Walks, origin, eager, rule_name


def main() raises:
    var args = argv()
    var moves = Int(String(args[1])) if len(args) > 1 else 10
    print("All walks of t moves (walks / distinct names / walks whose last move was a repeat)")
    for rule in range(5):
        var start = perf_counter_ns()
        var w = Walks(rule, moves)
        print(" ", rule_name(rule))
        for t in range(moves + 1):
            print("    t =", t, " ", w.count[t], "/", len(w.labels[t]), "/", w.repeating[t])
        print("    most repeats in one walk:", w.most, "  graphs built:", len(w.graphs), "  seconds:", Float64(perf_counter_ns() - start) / 1e9, flush=True)
    print("Graphs G1, G2, ... of the history that always jumps before moving (nodes/edges)")
    for rule in range(5):
        origin(rule, 10)
    print("Graphs of the walks that repeat on every graph")
    for rule in range(1, 5):
        eager(rule, 10, 400)
