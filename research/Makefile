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

.PHONY: verify gapfree witness
