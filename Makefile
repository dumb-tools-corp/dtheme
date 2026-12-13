# dtheme — V-native adaptive desktop theme engine & OKLab wallpaper classifier
# Builds `dtheme`, packages the Firefox `dtheme` WebExtension, and installs
# binaries, native messaging manifests, templates, and state links.
# Dependencies: v (V compiler), make, python3; optional: imagemagick (WebP)

PREFIX        ?= $(HOME)/.local
THEME_DIR     ?= $(HOME)/.config/theme
HYPR_DIR      ?= $(HOME)/.config/hypr
MOZ_HOSTS_1   := $(HOME)/.mozilla/native-messaging-hosts
MOZ_HOSTS_2   := $(HOME)/.config/mozilla/native-messaging-hosts

V             ?= v
VFLAGS        ?= -prod

V_SRCS        := $(wildcard src/*.v)
BIN_OUT       := build/dtheme
XPI_OUT       := build/dtheme.xpi

.PHONY: all xpi install install-templates install-firefox links reload check clean

all: $(BIN_OUT) $(XPI_OUT)

$(BIN_OUT): $(V_SRCS) v.mod
	@mkdir -p build
	$(V) $(VFLAGS) src -o $@

$(XPI_OUT): firefox/extension/manifest.json firefox/extension/background.js
	@mkdir -p build
	@python3 -c 'import zipfile; \
		z = zipfile.ZipFile("$(XPI_OUT)", "w", zipfile.ZIP_DEFLATED); \
		z.write("firefox/extension/manifest.json", "manifest.json"); \
		z.write("firefox/extension/background.js", "background.js"); \
		z.close()'

xpi: $(XPI_OUT)

install: all install-templates install-firefox links
	install -Dm755 $(BIN_OUT) $(PREFIX)/bin/dtheme
	install -Dm755 bin/dtheme-host $(PREFIX)/bin/dtheme-host
	@if [ ! -f $(THEME_DIR)/config.toml ]; then \
		$(PREFIX)/bin/dtheme init; \
	fi

install-templates:
	@mkdir -p $(THEME_DIR)/templates $(THEME_DIR)/themes $(THEME_DIR)/presets $(THEME_DIR)/state $(THEME_DIR)/sddm
	@for f in templates/*; do \
		install -Dm644 "$$f" "$(THEME_DIR)/$$f"; \
	done

install-firefox: $(XPI_OUT)
	@mkdir -p $(THEME_DIR)/firefox/chrome $(MOZ_HOSTS_1) $(MOZ_HOSTS_2)
	install -Dm644 $(XPI_OUT) $(THEME_DIR)/firefox/dtheme.xpi
	install -Dm644 firefox/chrome/userChrome.css $(THEME_DIR)/firefox/chrome/userChrome.css
	@for dir in "$(MOZ_HOSTS_1)" "$(MOZ_HOSTS_2)"; do \
		printf '{\n  "name": "dtheme",\n  "description": "dtheme live palette native messaging host",\n  "path": "%s/bin/dtheme-host",\n  "type": "stdio",\n  "allowed_extensions": ["dtheme@oarabile.local"]\n}\n' "$(PREFIX)" > "$$dir/dtheme.json"; \
	done

links:
	@mkdir -p $(PREFIX)/bin $(THEME_DIR)/state
	@if [ ! -f $(THEME_DIR)/state/mode ]; then echo dark > $(THEME_DIR)/state/mode; fi
	@if [ -d $(HYPR_DIR) ]; then \
		ln -sfn $(THEME_DIR)/state/mode $(HYPR_DIR)/theme-mode; \
	fi

reload:
	$(PREFIX)/bin/dtheme apply

check: $(BIN_OUT)
	@awk 'ENDFILE { if (FNR > 281) { printf "FAIL: %s has %d lines (max 281)\n", FILENAME, FNR; err = 1 } } END { exit err }' src/*.v
	@echo "OK: all V source files <= 281 lines and build succeeded"

clean:
	rm -rf build
