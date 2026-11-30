#!/bin/sh
# SPDX-FileCopyrightText: 2026 kimodelle
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Rebuild translate/ktakt.pot from the QML and JavaScript sources, merge it
# into every translate/*.po, and compile each catalog where Plasma looks for
# bundled applet translations:
#
#   contents/locale/<lang>/LC_MESSAGES/plasma_applet_<plugin id>.mo
#
# Needs gettext (xgettext, msgmerge, msgfmt).

set -eu

dir=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$dir/.." && pwd)
id=$(sed -n 's/.*"Id": *"\([^"]*\)".*/\1/p' "$root/metadata.json")
domain="plasma_applet_$id"
pot="$dir/ktakt.pot"

if [ -z "$id" ]; then
    echo "translate/build.sh: no plugin Id in metadata.json" >&2
    exit 1
fi

cd "$root"

xgettext --from-code=UTF-8 --language=JavaScript \
    --package-name=ktakt \
    --msgid-bugs-address="https://github.com/kimodelle/ktakt/issues" \
    --add-comments=TRANSLATORS \
    -ki18n:1 -ki18n:1,2 -ki18np:1,2 -ki18nc:1c,2 -ki18ncp:1c,2,3 \
    -ktr:1 \
    -o "$pot" contents/ui/*.qml contents/ui/util.js contents/config/*.qml

# xgettext stamps the current time into the header, and msgmerge copies it into
# every catalog, so each build would dirty the working tree. Drop the field: the
# same sources then produce byte-identical output.
sed -i '/^"POT-Creation-Date: /d' "$pot"

merged=0
for po in "$dir"/*.po; do
    [ -f "$po" ] || continue
    msgmerge --quiet --update --backup=none "$po" "$pot"
    merged=1
done

# A merge leaves a new English string untranslated and a changed one fuzzy. Ship
# either and the catalog silently lacks the message, so stop before compiling.
# dev/translation-check.py is the same check make check runs.
if [ "$merged" = 1 ]; then
    if ! report=$(python3 dev/translation-check.py 2>&1); then
        printf '%s\n' "$report" >&2
        echo "translate/build.sh: catalogs are incomplete, no .mo was written" >&2
        exit 1
    fi
fi

for po in "$dir"/*.po; do
    [ -f "$po" ] || continue
    language=$(basename "$po" .po)
    mkdir -p "contents/locale/$language/LC_MESSAGES"
    msgfmt --check -o "contents/locale/$language/LC_MESSAGES/$domain.mo" "$po"
    echo "built contents/locale/$language/LC_MESSAGES/$domain.mo"
done
