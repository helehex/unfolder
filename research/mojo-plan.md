# Mojo library plan

Starting point: `../legacy/mojo/nova`, which has graph collections, `rules.mojo`
(`unfold`, `follow`, `multiway`) and tests. Your `TODO.md` asks for step 7,
more efficient implementations and an isomorphism check.

Proposed scope, to be agreed with the author before writing:
- compact graph type (CSR) and `unfold(G, r)`
- path-length sets D(v): exhaustive with bitmasks; randomised witness search
- histories as words; export for drawing
- checks that mirror `../src/verify.py`, used as the oracle

Step 7 is the graph of 1189 nodes unfolded once more. From the path-length searches it
has at least 191,000 living nodes, and enumerating paths will not finish; it needs a
better idea (gap-freeness from the origin, which is open, plus longest paths would be one).
