"""Writes walks of the even-choice walker (unfolding/lazy.mojo) with the nodes it had
open, for the Lean model (lean/Unfolding/Walker.lean) to replay: every walk of DEPTH
moves, then WALKS seeded walks of LENGTH moves.

Run: mojo run tasks.mojo check-walker
"""

from std.random import random_ui64, seed

from unfolding.lazy import Walker

comptime DEPTH = 10
comptime WALKS = 300
comptime LENGTH = 30


def nodes(list: List[Int]) -> String:
    var out = String("")
    for i in range(len(list)):
        if i:
            out += " "
        out += String(list[i])
    return out^


def every(w: Walker, depth: Int, choices: String, seen: String, mut inputs: List[String], mut outputs: List[String]) raises:
    var next = w.copy()
    var open = next.moves()
    if depth == 0:
        inputs.append(choices)
        outputs.append(seen + nodes(open) + "|" + nodes(next.label()))
        return
    for i in range(len(open) + 1):
        var after = next.copy()
        after.take(open, i)
        every(after, depth - 1, choices + String(i) + " ", seen + nodes(open) + ";", inputs, outputs)


def main() raises:
    var inputs = List[String]()
    var outputs = List[String]()
    every(Walker(), DEPTH, "", "", inputs, outputs)
    var all_ = len(inputs)
    seed(1)
    for _ in range(WALKS):
        var w = Walker()
        var choices = String("")
        var seen = String("")
        for _ in range(LENGTH):
            var open = w.moves()
            var i = Int(random_ui64(0, UInt64(len(open))))
            choices += String(i) + " "
            seen += nodes(open) + ";"
            w.take(open, i)
        var open = w.moves()
        inputs.append(choices)
        outputs.append(seen + nodes(open) + "|" + nodes(w.label()))
    with open("build/walker-choices.txt", "w") as f:
        f.write("\n".join(inputs) + "\n")
    with open("build/walker-mojo.txt", "w") as f:
        f.write("\n".join(outputs) + "\n")
    print("walker:", all_, "walks of", DEPTH, "moves and", WALKS, "of", LENGTH)
