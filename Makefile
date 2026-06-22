# sml-pdf build
#
#   make            build the test binary with MLton (default)
#   make test       build + run tests under MLton
#   make test-poly  run tests under Poly/ML (use-and-run; no link step)
#   make all-tests  run the suite under both compilers
#   make example    build + run the demo
#   make clean      remove build artifacts
#
# Layout B (dependent): own sources live in src/; sml-deflate (which itself
# vendors sml-codec for CRC-32) is vendored under lib/ and loaded first.

MLTON      ?= mlton
POLY       ?= poly
BIN        := bin
DEFDIR     := lib/github.com/sjqtentacles/sml-deflate
CODECDIR   := lib/github.com/sjqtentacles/sml-codec
TEST_MLB   := test/test.mlb
SRCS       := $(wildcard $(CODECDIR)/* $(DEFDIR)/* src/* test/*.sml) $(TEST_MLB)

.PHONY: all test poly test-poly all-tests example clean

all: $(BIN)/test-mlton

example: $(BIN)/demo
	./$(BIN)/demo

$(BIN)/demo: $(SRCS) examples/demo.sml examples/sources.mlb | $(BIN)
	$(MLTON) -output $@ examples/sources.mlb

$(BIN)/test-mlton: $(SRCS) | $(BIN)
	$(MLTON) -output $@ $(TEST_MLB)

test: $(BIN)/test-mlton
	$(BIN)/test-mlton

# Poly/ML has no native .mlb support; the suite runs at top level and exits on
# its own. Load the vendored CRC-32 + inflate + deflate + zlib first (in
# dependency order), then the pdf sources, then the test driver.
poly test-poly:
	printf 'use "$(CODECDIR)/crc32.sig";\nuse "$(CODECDIR)/crc32.sml";\nuse "$(DEFDIR)/inflate.sig";\nuse "$(DEFDIR)/inflate.sml";\nuse "$(DEFDIR)/deflate.sig";\nuse "$(DEFDIR)/deflate.sml";\nuse "$(DEFDIR)/zlib.sig";\nuse "$(DEFDIR)/zlib.sml";\nuse "src/afm.sml";\nuse "src/pdf.sig";\nuse "src/pdf.sml";\nuse "test/harness.sml";\nuse "test/support.sml";\nuse "test/test_afm.sml";\nuse "test/test_structure.sml";\nuse "test/test_determinism.sml";\nuse "test/entry.sml";\nuse "test/main.sml";\n' | $(POLY) -q --error-exit

all-tests: test test-poly

$(BIN):
	mkdir -p $(BIN)

clean:
	rm -f $(BIN)/test-mlton $(BIN)/demo
