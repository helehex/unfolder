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
	mojo run -I mojo -I experiments mojo/draw_ingredients.mojo

# Draw a history: make draw H="0 00 011 0110"
draw:
	mojo run -I mojo mojo/draw.mojo $(H)

check-docs:
	mojo run mojo/check_docs.mojo

check: check-docs
	mojo run -I mojo mojo/test_unfolding.mojo
	mojo run -I mojo mojo/test_store.mojo
	mojo run -I mojo mojo/test_figures.mojo

.PHONY: check check-docs verify gapfree witness figures draw
