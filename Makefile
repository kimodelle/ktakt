NAME    := ktakt
VERSION := $(shell sed -n 's/.*"Version": "\([^"]*\)".*/\1/p' metadata.json)
PLUGIN  := io.github.kimodelle.ktakt
PACKAGE := dist/$(NAME)-$(VERSION).plasmoid

# Written while a panel/tray move waits for the next Plasma start.
CONFIG  := $(or $(XDG_CONFIG_HOME),$(HOME)/.config)
STATE   := $(or $(XDG_STATE_HOME),$(HOME)/.local/state)
HOOK    := $(CONFIG)/plasma-workspace/env/ktakt-placement.sh

.PHONY: check lint translations i18n stage install upgrade uninstall clean-state package clean

check: lint translations

lint:
	qmllint contents/ui/*.qml contents/config/*.qml

# Fails on untranslated or fuzzy messages, missing source strings, lost
# placeholders, and a template older than the sources.
translations:
	python3 dev/translation-check.py

# Template, .po merge and the .mo catalogs Plasma loads from the package.
i18n:
	sh translate/build.sh

stage: i18n
	rm -rf build/package
	mkdir -p build/package
	cp -r metadata.json contents build/package/

install: stage
	kpackagetool6 --type Plasma/Applet --install build/package

upgrade: stage
	kpackagetool6 --type Plasma/Applet --upgrade build/package

uninstall: clean-state
	kpackagetool6 --type Plasma/Applet --remove $(PLUGIN)

# A pending move leaves a session-start hook and a marker behind; drop both so
# uninstalling really removes KTakt from the session.
clean-state:
	rm -f $(HOOK)
	rm -rf $(STATE)/ktakt

package: check i18n
	mkdir -p dist
	rm -f $(PACKAGE)
	python3 -m zipfile -c $(PACKAGE) metadata.json contents
	@echo "built $(PACKAGE)"

clean:
	rm -rf dist build
