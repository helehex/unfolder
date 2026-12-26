"""Compare the fast exact solver (mojo/lengths_of.mojo) with the reference
path_lengths on every (graph, root) pair of G1..G5, and on random graphs rich in
cut vertices and twins, where its two reductions bite.
Needs networkx. Usage, from research/:
    python3 src/check_lengths.py BINARY      (BINARY: built lengths_of.mojo)
"""
import random
import subprocess
import sys
import tempfile
from unfolding import path_lengths


def random_graph(rng):
    """A connected graph grown by pendants, twins and chords."""
    g = {0: set()}
    for v in range(1, rng.randint(2, 14)):
        u = rng.randrange(v)
        g[v] = set(g[u]) if rng.random() < 0.3 and g[u] else {u}
        if rng.random() < 0.3:
            g[v].add(rng.randrange(v))
        for w in g[v]:
            g[w].add(v)
    return g


def read(path):
    with open(path) as f:
        tokens = iter(f.read().split())
    for _ in tokens:  # tag
        n, r = int(next(tokens)), int(next(tokens))
        yield {v: {int(next(tokens)) for _ in range(int(next(tokens)))} for v in range(n)}, r


with tempfile.TemporaryDirectory() as d:
    graphs, out = f"{d}/graphs.txt", f"{d}/out.txt"
    subprocess.run([sys.executable, "src/all_histories.py", graphs], check=True)
    rng = random.Random(1)
    with open(graphs, "a") as f:
        for i in range(5000):
            g = random_graph(rng)
            f.write(f"R{i} {len(g)} {rng.randrange(len(g))}\n")
            for v in g:
                f.write(f"{len(g[v])} {' '.join(map(str, sorted(g[v])))}\n")
    subprocess.run([sys.argv[1], graphs, out], check=True)
    with open(out) as f:
        lines = f.read().splitlines()
    pairs = list(read(graphs))
    assert len(lines) == len(pairs)
    for (g, r), line in zip(pairs, lines):
        D = path_lengths(g, r)
        got = [set(map(int, s.split())) for s in line.split(";")[:-1]]
        assert got == [D[v] for v in g], (g, r)
    print(f"exact solver matches path_lengths on {len(pairs)} (graph, root) pairs")
