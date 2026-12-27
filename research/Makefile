CFLAGS = -O3 -march=native
PY = python3

build/%: search/%.c
	@mkdir -p build
	$(CC) $(CFLAGS) $< -o $@

verify:
	$(PY) src/verify.py

gapfree: build/gapfree
	$(PY) src/all_histories.py build/all.txt
	build/gapfree build/all.txt

# G6 of the history 0^w; takes about a quarter of an hour
witness: build/witness
	$(PY) src/export_history.py 000000 build/g6.txt
	build/witness build/g6.txt 150

# Redraw the notes' figures (needs Mojo, pdflatex and pdftocairo)
figures:
	mojo run -I mojo mojo/draw_figures.mojo
	mojo run -I mojo mojo/draw_picture.mojo
	mojo run -I mojo mojo/draw_plan.mojo
	mojo run -I mojo mojo/draw_notes.mojo
	mojo run -I mojo mojo/draw_shortcut.mojo
	mojo run -I mojo mojo/draw_no_stay.mojo
	mojo run -I mojo mojo/draw_origin.mojo
	mojo run -I mojo mojo/draw_geometry.mojo
	mojo run -I mojo mojo/draw_walks.mojo
	mojo run -I mojo mojo/draw_cutoffs.mojo
	mojo run -I mojo mojo/draw_causal.mojo
	mojo run -I mojo mojo/draw_growth_constant.mojo
	mojo run -I mojo -I experiments mojo/draw_ingredients.mojo
	mojo run -I mojo -I experiments mojo/draw_memories.mojo
	mojo run -I mojo -I experiments mojo/draw_higher.mojo
	mojo run -I mojo -I experiments mojo/draw_step_back.mojo
	mojo run -I mojo -I experiments mojo/draw_granular.mojo
	mojo run -I mojo -I experiments mojo/draw_granular_walks.mojo
	mojo run -I mojo mojo/draw_jumps.mojo
	mojo run -I mojo -I experiments mojo/draw_total_rules.mojo

# Draw a history: make draw H="0 00 011 0110"
draw:
	mojo run -I mojo mojo/draw.mojo $(H)

# D on G6 of 0^w: rebuild every length from the saved paths, then check the
# table of bounds (about 5 minutes; needs Mojo and networkx)
lengths:
	@mkdir -p build
	gzip -dc witnesses/g6-stationary-ends.paths.gz > build/g6-ends.paths
	mojo run -I mojo mojo/search_g6.mojo 60 0 5 build/g6-found.txt witnesses/*.txt build/g6-ends.paths
	$(PY) lengths/table.py build/g6-found.txt

check-docs:
	mojo run mojo/check_docs.mojo

check-figures:
	mojo run -I mojo mojo/check_figures.mojo

# Transparent PNG of one figure: make png F=figures/x.svg OUT=/path/x.png
png:
	mojo run -I mojo mojo/export_png.mojo $(F) $(OUT)

check: check-docs check-figures
	mojo run -I mojo mojo/test_unfolding.mojo
	mojo run -I mojo mojo/test_store.mojo
	mojo run -I mojo mojo/test_figures.mojo
	mojo run -I mojo mojo/test_lengths.mojo
	mojo run -I mojo mojo/test_symmetry.mojo

# The slower checks behind claims in the notes (a few minutes). Each run has a
# time and a memory limit (kB).
LIMIT = ulimit -d 8000000; timeout 900
check-all: check verify
	for p in check_gaps check_symmetry check_gauge check_roots check_shortcut check_geometry limit_shells walks walk_length observer; do \
	  echo "== $$p"; $(LIMIT) mojo run -I mojo mojo/$$p.mojo || exit 1; done
	# Lean reserves far more memory than it uses, so it gets a time limit only.
	cd lean && timeout 900 lake build

bench:
	$(LIMIT) mojo run -I mojo mojo/bench.mojo

# Times this library against that of an earlier commit, on the same machine:
# make bench-compare BASE=<commit>. Fails when a result differs, or a workload
# over 50 ms got more than 1.25 times slower.
BASE = origin/main
bench-compare:
	rm -rf build/base && mkdir -p build/base
	git archive $(BASE) mojo | tar -x -C build/base
	# Mojo imports from the source file's own folder first, so build a copy there.
	cp mojo/bench.mojo build/base/mojo/
	mojo build -I build/base/mojo build/base/mojo/bench.mojo -o build/bench-base
	mojo build -I mojo mojo/bench.mojo -o build/bench-new
	$(LIMIT) build/bench-base > build/base.tsv
	$(LIMIT) build/bench-new > build/new.tsv
	awk -F'\t' 'NR==FNR { ms[$$1] = $$2; out[$$1] = $$3; next } \
	  { flag = ""; if ($$3 != out[$$1]) { flag = "RESULT CHANGED"; bad = 1 } \
	    else if ($$2 > 50 && $$2 > 1.25 * ms[$$1]) { flag = "SLOWER"; bad = 1 } \
	    else if (ms[$$1] > 50 && ms[$$1] > 1.25 * $$2) flag = "faster"; \
	    printf "%-18s %8d %8d ms  %s\n", $$1, ms[$$1], $$2, flag } \
	  END { exit bad }' build/base.tsv build/new.tsv

.PHONY: check-all bench bench-compare check check-docs check-figures png verify gapfree witness figures draw lengths
