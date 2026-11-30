NAME    := ktakt
VERSION := $(shell sed -n 's/.*"Version": "\([^"]*\)".*/\1/p' metadata.json)
PLUGIN  := io.github.jbot.ktakt
PACKAGE := dist/$(NAME)-$(VERSION).plasmoid

.PHONY: check lint stage install upgrade uninstall package clean

check: lint

lint:
	qmllint contents/ui/*.qml contents/config/*.qml

stage:
	rm -rf build/package
	mkdir -p build/package
	cp -r metadata.json contents build/package/

install: stage
	kpackagetool6 --type Plasma/Applet --install build/package

upgrade: stage
	kpackagetool6 --type Plasma/Applet --upgrade build/package

uninstall:
	kpackagetool6 --type Plasma/Applet --remove $(PLUGIN)

package: lint
	mkdir -p dist
	rm -f $(PACKAGE)
	python3 -m zipfile -c $(PACKAGE) metadata.json contents
	@echo "built $(PACKAGE)"

clean:
	rm -rf dist build
