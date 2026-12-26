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
	mojo run -I mojo mojo/draw_notes.mojo
	mojo run -I mojo mojo/draw_shortcut.mojo
	mojo run -I mojo mojo/draw_no_stay.mojo
	mojo run -I mojo mojo/draw_origin.mojo
	mojo run -I mojo mojo/draw_growth_constant.mojo
	mojo run -I mojo -I experiments mojo/draw_ingredients.mojo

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

.PHONY: check check-docs check-figures png verify gapfree witness figures draw lengths
