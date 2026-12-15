PREFIX ?= $(HOME)/.local
V      ?= v
VFLAGS ?= -prod
BIN    := build/dtheme
SRCS   := $(wildcard src/*.v)

.PHONY: all install check clean

all: $(BIN)

$(BIN): $(SRCS) v.mod
	@mkdir -p build
	$(V) $(VFLAGS) src -o $@

install: $(BIN)
	install -Dm755 $(BIN) $(PREFIX)/bin/dtheme

check: $(BIN)
	@awk 'ENDFILE { if (FNR > 281) { printf "FAIL: %s has %d lines (max 281)\n", FILENAME, FNR; err = 1 } } END { exit err }' src/*.v
	@echo "OK"

clean:
	rm -rf build
