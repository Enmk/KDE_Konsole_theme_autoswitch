SHELL   := /bin/bash
VERSION := 0.1.0
DIST    := dist
# Prefer nfpm on PATH; fall back to the repo-local copy fetched by tests.
NFPM    ?= $(shell command -v nfpm 2>/dev/null || echo ./.tools/nfpm)

.PHONY: all lint package deb rpm test clean

all: package

lint:
	shellcheck bin/konsole-set-profile bin/konsole-theme-sync install.sh uninstall.sh \
	           packaging/scripts/postinstall.sh packaging/scripts/preremove.sh

package: deb rpm

deb:
	@mkdir -p $(DIST)
	$(NFPM) package --config packaging/nfpm.yaml --packager deb --target $(DIST)

rpm:
	@mkdir -p $(DIST)
	$(NFPM) package --config packaging/nfpm.yaml --packager rpm --target $(DIST)

# Build packages (if needed) then run the multi-distro container matrix.
test: package
	tests/run.sh

clean:
	rm -rf $(DIST)
