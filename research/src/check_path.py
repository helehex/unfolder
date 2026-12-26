"""Check saved witness paths against the reference unfolding, independently of
whatever search found them. Usage: check_path.py FILE...

A file lists one node per line as its depth word, starting at the root. The
graph is G_k of the history 0^w, where k is the number of letters in a word.
"""
import sys
from unfolding import history, word

for name in sys.argv[1:]:
    with open(name) as f:
        path = [tuple(map(int, line.split("."))) for line in f if not line.startswith("#")]
    *_, (g, r) = history("0" * len(path[0]))
    node = {word(x): x for x in g}
    assert path[0] == word(r), "does not start at the root"
    assert len(set(path)) == len(path), "repeats a node"
    for a, b in zip(path, path[1:]):
        assert node[b] in g[node[a]], f"not an edge: {a} {b}"
    print(f"{name}: self-avoiding path of length {len(path) - 1}, ends at {path[-1]}")
