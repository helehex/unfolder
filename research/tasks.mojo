"""The project's commands, run from research/.

    mojo run tasks.mojo check                 notes, figures, then the tests
    mojo run tasks.mojo check-all             adds the slower claim checks and the Lean build
    mojo run tasks.mojo check-walker          the walker against its proved Lean model
    mojo run tasks.mojo figures               redraws the figures of the notes (needs LaTeX)
    mojo run tasks.mojo bench                 times the slow paths
    mojo run tasks.mojo bench-compare [BASE]  against an earlier commit (origin/main)
    mojo run tasks.mojo lengths               D on G6 of 0^w from the saved paths (5 minutes)
    mojo run tasks.mojo verify                quick re-check of the main claims
    mojo run tasks.mojo gapfree               every history, for gaps in path lengths
"""

from std.ffi import external_call
from std.sys import argv

# Each slow run gets a time and a memory limit (kB).
comptime LIMIT = "ulimit -d 8000000; timeout 900 "


def sh(var command: String) raises:
    """Runs a shell command, showing its output, and raises if it fails."""
    print(command, flush=True)
    var terminated = command + "\0"  # C wants a zero byte at the end
    var status = external_call["system", Int32](terminated.unsafe_ptr())
    if status != 0:
        raise Error("failed: " + command)


def mojo(program: String, args: String = "", limit: String = "") raises:
    var include = "-I mojo -I experiments " if program.startswith("draw_") else "-I mojo "
    sh(limit + "mojo run " + include + "mojo/" + program + ".mojo" + args)


def check() raises:
    mojo("check_docs")
    mojo("check_figures")
    for name in ["unfolding", "store", "figures", "lengths", "symmetry", "total", "sample", "causal", "proofs", "free", "lattice", "counts", "timed", "windows"]:
        mojo("test_" + name)


def figures() raises:
    for name in [
        "figures", "picture", "plan", "notes", "shortcut", "no_stay", "origin",
        "geometry", "walks", "shallow", "cutoffs", "causal", "growth_constant",
        "ingredients", "memories", "edge_rule", "higher", "step_back", "granular", "events",
        "granular_walks", "total", "total_rules", "walk_pairs", "join", "spacetime", "variants", "lattice", "walk", "tree", "enabling", "trim", "open", "clocks", "detour", "proofs", "unit_time", "counts", "free",
        "levels", "histories", "memory_ladder", "once",
    ]:
        mojo("draw_" + name)


def verify() raises:
    mojo("check_claims")


def check_walker() raises:
    """The Mojo walker and its Lean model, which is the one proved, move for move."""
    sh("mkdir -p build")
    mojo("trace_walker")
    sh("cd lean && timeout 900 lake build walker_trace")
    sh("lean/.lake/build/bin/walker_trace < build/walker-choices.txt > build/walker-lean.txt")
    sh("cmp build/walker-mojo.txt build/walker-lean.txt")


def unpack() raises:
    """The saved paths and per-node certificates, into build/."""
    sh("mkdir -p build && gzip -dc witnesses/g6-stationary-ends.paths.gz > build/g6-ends.paths")
    sh("gzip -dc lengths/upper-nodes.txt.gz > build/upper-nodes.txt")


def table(found: String = "") raises:
    """Lower and upper bounds on every node of G6, from the saved proofs."""
    unpack()
    mojo("table", " build/g6-ends.paths build/upper-nodes.txt" + found)


def check_all() raises:
    check()
    verify()
    table()
    mojo("check_paths", " witnesses/*.txt")
    for name in [
        "check_lengths", "check_gapfree", "core_pendant",
        "check_gaps", "check_symmetry", "check_gauge", "check_roots",
        "check_shortcut", "check_shallow", "check_geometry", "limit_shells", "walks",
        "walk_length", "observer", "check_core_obstruction", "check_lift",
        "check_dead", "check_leaf_bound", "check_birth_lines",
        "check_pasts", "check_walk_graphs", "check_levels",
    ]:
        mojo(name, limit=LIMIT)
    # Lean reserves far more memory than it uses, so it gets a time limit only.
    sh("cd lean && timeout 900 lake build")
    check_walker()


def timings(path: String) raises -> Dict[String, Tuple[Int, String]]:
    """The (milliseconds, result) of each workload bench.mojo wrote."""
    var out = Dict[String, Tuple[Int, String]]()
    with open(path, "r") as f:
        for line in f.read().split("\n"):
            var parts = line.split("\t")
            if len(parts) >= 3:
                out[String(parts[0])] = (atol(parts[1]), String(parts[2]))
    return out^


def bench_compare(base: String) raises:
    """Fails when a result differs, or a workload over 50 ms got more than
    1.25 times slower."""
    sh("rm -rf build/base && mkdir -p build/base")
    sh("git archive " + base + " mojo | tar -x -C build/base")
    # Mojo imports from the source file's own folder first, so build a copy there.
    sh("cp mojo/bench.mojo build/base/mojo/")
    sh("mojo build -I build/base/mojo build/base/mojo/bench.mojo -o build/bench-base")
    sh("mojo build -I mojo mojo/bench.mojo -o build/bench-new")
    sh(LIMIT + "build/bench-base > build/base.tsv")
    sh(LIMIT + "build/bench-new > build/new.tsv")
    var old = timings("build/base.tsv")
    var bad = False
    for entry in timings("build/new.tsv").items():
        var ms = entry.value[0]
        var flag = String("")
        var before = 0
        if entry.key in old:
            before = old[entry.key][0]
            if entry.value[1] != old[entry.key][1]:
                flag, bad = "RESULT CHANGED", True
            elif ms > 50 and 4 * ms > 5 * before:
                flag, bad = "SLOWER", True
            elif before > 50 and 4 * before > 5 * ms:
                flag = "faster"
        else:
            flag, bad = "RESULT CHANGED", True
        print(entry.key, before, ms, "ms", flag, sep="  ")
    if bad:
        raise Error("bench-compare: a result changed or a workload got slower")


def main() raises:
    var args = argv()
    var task = String(args[1]) if len(args) > 1 else String("")
    if task == "check":
        check()
    elif task == "check-all":
        check_all()
    elif task == "check-walker":
        check_walker()
    elif task == "figures":
        figures()
    elif task == "verify":
        verify()
    elif task == "bench":
        mojo("bench", limit=LIMIT)
    elif task == "bench-compare":
        bench_compare(String(args[2]) if len(args) > 2 else String("origin/main"))
    elif task == "lengths":
        unpack()
        mojo("search_g6", " 60 0 5 build/g6-found.txt witnesses/*.txt build/g6-ends.paths")
        table(" build/g6-found.txt")
    elif task == "gapfree":
        mojo("check_gapfree")
    else:
        raise Error("tasks: check, check-all, check-walker, figures, bench, bench-compare, lengths, verify, gapfree")
