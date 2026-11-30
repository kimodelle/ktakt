NAME    := ktakt
VERSION := $(shell sed -n 's/.*"Version": "\([^"]*\)".*/\1/p' metadata.json)
PLUGIN  := io.github.jbot.ktakt
PACKAGE := $(NAME)-$(VERSION).plasmoid

.PHONY: check lint install upgrade uninstall package clean

check: lint

lint:
	qmllint contents/ui/*.qml contents/config/*.qml

install:
	kpackagetool6 --type Plasma/Applet --install .

upgrade:
	kpackagetool6 --type Plasma/Applet --upgrade .

uninstall:
	kpackagetool6 --type Plasma/Applet --remove $(PLUGIN)

package: lint
	rm -f $(PACKAGE)
	python3 -m zipfile -c $(PACKAGE) metadata.json contents
	@echo "built $(PACKAGE)"

clean:
	rm -f *.plasmoid
