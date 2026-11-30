#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 kimodelle
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Checks every catalog against the source template: no untranslated or fuzzy
# message, every source message merged into the catalog, and no placeholder
# lost or invented. Also fails when the template itself is older than the
# sources, which would hide newly added English strings. Prints PASS/FAIL lines
# and RESULT pass=<n> fail=<n>.
#
#   python3 dev/translation-check.py                 # translate/*.po
#   python3 dev/translation-check.py --pot X a.po    # named catalogs
#
# Kept in step with translate/build.sh (same sources and xgettext keywords).

import glob
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = ["contents/ui/*.qml", "contents/ui/util.js", "contents/config/*.qml"]
KEYWORDS = [
    "-ki18n:1", "-ki18n:1,2", "-ki18np:1,2", "-ki18nc:1c,2", "-ki18ncp:1c,2,3",
    "-ktr:1",
]


def unquote(text):
    text = text.strip()
    if len(text) >= 2 and text.startswith('"') and text.endswith('"'):
        text = text[1:-1]
    out = []
    i = 0
    while i < len(text):
        char = text[i]
        if char == "\\" and i + 1 < len(text):
            out.append({"n": "\n", "t": "\t"}.get(text[i + 1], text[i + 1]))
            i += 2
        else:
            out.append(char)
            i += 1
    return "".join(out)


def parse(path):
    """Return (entries, nplurals) for a .po or .pot file."""
    text = open(path, encoding="utf-8").read()
    entries = []
    nplurals = 2
    for block in text.split("\n\n"):
        if not block.strip():
            continue
        entry = {"flags": [], "ctxt": None, "msgid": None, "plural": None, "msgstrs": {}}
        target = None
        for line in block.splitlines():
            line = line.strip()
            if not line or line.startswith("#~"):
                continue
            if line.startswith("#"):
                if line.startswith("#,"):
                    entry["flags"] += [flag.strip() for flag in line[2:].split(",") if flag.strip()]
                continue
            if line.startswith("msgctxt "):
                target = "ctxt"
                entry["ctxt"] = unquote(line[8:])
            elif line.startswith("msgid_plural "):
                target = "plural"
                entry["plural"] = unquote(line[13:])
            elif line.startswith("msgid "):
                target = "msgid"
                entry["msgid"] = unquote(line[6:])
            elif re.match(r"msgstr(\[\d+\])?\s", line):
                index = int(re.search(r"\[(\d+)\]", line).group(1)) if "[" in line else 0
                target = ("str", index)
                entry["msgstrs"][index] = unquote(line.split(" ", 1)[1])
            elif line.startswith('"'):
                if target == "ctxt":
                    entry["ctxt"] = (entry["ctxt"] or "") + unquote(line)
                elif target == "msgid":
                    entry["msgid"] = (entry["msgid"] or "") + unquote(line)
                elif target == "plural":
                    entry["plural"] = (entry["plural"] or "") + unquote(line)
                elif isinstance(target, tuple):
                    entry["msgstrs"][target[1]] += unquote(line)
        if entry["msgid"] == "" and entry["plural"] is None:
            found = re.search(r"nplurals\s*=\s*(\d+)", entry["msgstrs"].get(0, ""))
            if found:
                nplurals = int(found.group(1))
            continue
        entries.append(entry)
    return entries, nplurals


def placeholders(text):
    return set(re.findall(r"%(\d+)", text or ""))


def key(entry):
    return (entry["ctxt"] or "", entry["msgid"], entry["plural"] or "")


def fresh_template():
    """Extract the sources with the same settings as translate/build.sh."""
    handle, path = tempfile.mkstemp(suffix=".pot")
    os.close(handle)
    files = []
    for pattern in SOURCES:
        files += sorted(glob.glob(os.path.join(ROOT, pattern)))
    command = [
        "xgettext", "--from-code=UTF-8", "--language=JavaScript",
        "--package-name=ktakt",
        "--msgid-bugs-address=https://github.com/kimodelle/ktakt/issues",
        "--add-comments=TRANSLATORS",
    ] + KEYWORDS + ["-o", path] + files
    try:
        subprocess.run(command, cwd=ROOT, check=True, capture_output=True)
        return path
    except (OSError, subprocess.CalledProcessError):
        os.unlink(path)
        return None


def check_catalog(path, template_keys):
    entries, nplurals = parse(path)
    failures = []
    untranslated = []
    fuzzy = []
    broken = []
    for entry in entries:
        label = entry["msgid"]
        if "fuzzy" in entry["flags"]:
            fuzzy.append(label)
        if entry["plural"] is not None:
            missing = [i for i in range(nplurals) if not entry["msgstrs"].get(i)]
            if missing:
                untranslated.append("%s (plural form %s empty)" % (label, ", ".join(str(i) for i in missing)))
        elif not entry["msgstrs"].get(0):
            untranslated.append(label)
        wanted = placeholders(entry["msgid"]) | placeholders(entry["plural"])
        for index in sorted(entry["msgstrs"]):
            got = placeholders(entry["msgstrs"][index])
            lost = wanted - got
            added = got - wanted
            if lost:
                broken.append("%s: placeholder %s missing" % (label, ", ".join("%" + p for p in sorted(lost))))
            if added:
                broken.append("%s: unexpected placeholder %s" % (label, ", ".join("%" + p for p in sorted(added))))

    for label in untranslated:
        failures.append("untranslated: %s" % label)
    for label in fuzzy:
        failures.append("fuzzy: %s" % label)
    failures += broken

    present = {key(entry) for entry in entries}
    for missing in sorted(template_keys - present):
        failures.append("not merged from the template: %s" % missing[1])

    name = os.path.relpath(path, ROOT)
    if failures:
        for failure in failures:
            print("FAIL %s: %s" % (name, failure))
        return 0, len(failures)
    print("PASS %s: %d messages translated, no fuzzy entries, placeholders intact"
          % (name, len(entries)))
    return 1, 0


def main(argv):
    pot = os.path.join(ROOT, "translate", "ktakt.pot")
    catalogs = []
    expect_value = False
    for arg in argv:
        if expect_value:
            pot = arg
            expect_value = False
        elif arg == "--pot":
            expect_value = True
        elif arg.startswith("-"):
            print("unknown option: %s" % arg, file=sys.stderr)
            return 2
        else:
            catalogs.append(arg)
    if not catalogs:
        catalogs = sorted(glob.glob(os.path.join(ROOT, "translate", "*.po")))
    if not catalogs:
        print("FAIL no catalogs found in translate/")
        print("\nRESULT pass=0 fail=1")
        return 1

    passed = 0
    failed = 0

    template_path = os.path.join(ROOT, "translate", "ktakt.pot")
    template_keys = {key(entry) for entry in parse(template_path)[0]} if os.path.exists(template_path) else set()

    for catalog in catalogs:
        ok, bad = check_catalog(catalog, template_keys)
        passed += ok
        failed += bad

    # A template older than the sources means new English strings would ship
    # untranslated without any catalog looking incomplete.
    if shutil.which("xgettext") is None:
        print("SKIP template freshness: xgettext not found")
    else:
        fresh = fresh_template()
        if fresh is None:
            print("FAIL template freshness: xgettext could not read the sources")
            failed += 1
        else:
            try:
                fresh_keys = {key(entry) for entry in parse(fresh)[0]}
                if fresh_keys == template_keys:
                    print("PASS translate/ktakt.pot matches the sources")
                    passed += 1
                else:
                    new_keys = fresh_keys - template_keys
                    gone_keys = template_keys - fresh_keys
                    print("FAIL translate/ktakt.pot is out of date: %d new, %d removed message(s); run make i18n"
                          % (len(new_keys), len(gone_keys)))
                    failed += 1
            finally:
                os.unlink(fresh)

    print("\nRESULT pass=%d fail=%d" % (passed, failed))
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
