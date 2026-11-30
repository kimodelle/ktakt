#!/bin/bash
# SPDX-FileCopyrightText: 2026 kimodelle
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Sandbox checks for contents/bin/ktakt-placement. Every case gets its own
# layout file, config and state directory, so nothing here touches the running
# desktop. Prints RESULT pass=<n> fail=<n>.
#
#   bash dev/placement-check.sh

set -u
repo=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd) || exit 1
helper="$repo/contents/bin/ktakt-placement"

pass=0
fail=0
check() {
    if eval "$2"; then
        printf 'PASS %s\n' "$1"
        pass=$((pass + 1))
    else
        printf 'FAIL %s\n' "$1"
        fail=$((fail + 1))
    fi
}

setup() {
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/ktakt-check.XXXXXX")
    mkdir -p "$tmp/state"
    cfg="$tmp/plasma-org.kde.plasma.desktop-appletsrc"
}

trap 'rm -rf "${tmp:-}"' EXIT

run() {
    env XDG_CONFIG_HOME="$tmp" XDG_STATE_HOME="$tmp/state" XDG_RUNTIME_DIR="$tmp" \
        KTAKT_PLACEMENT_FORCE=1 sh "$helper" "$@"
}

marker_gone() { [ ! -f "$tmp/state/ktakt/placement" ]; }
hook_present() { [ -x "$tmp/plasma-workspace/env/ktakt-placement.sh" ]; }
backups() { ls "$tmp"/plasma-org.kde.plasma.desktop-appletsrc.bak-ktakt-* 2>/dev/null | wc -l; }

count_roots() { grep -c "^plugin=io.github.kimodelle.ktakt$" "$cfg"; }
ktakt_id() { grep -B2 "^plugin=io.github.kimodelle.ktakt$" "$cfg" | sed -n 's/.*\[\([0-9]*\)\]$/\1/p' | head -1; }
# Split a tray item list into one entry per line, key stripped.
extra_items() { sed -n 's/^extraItems=//p' "$cfg" | tr "," "\n"; }
hidden_items() { sed -n 's/^hiddenItems=//p' "$cfg" | tr "," "\n"; }

# A layout shaped like a stock desktop: one panel, a tray on it holding KTakt.
fixture_tray() {
    setup
    cat >"$cfg" <<'EOF'
[Containments][2]
activityId=
formfactor=2
lastScreen=0
location=4
plugin=org.kde.panel

[Containments][2][Applets][7]
activityId=
formfactor=0
location=0
plugin=org.kde.plasma.systemtray

[Containments][2][Applets][7][General]
extraItems=org.kde.plasma.clipboard,org.kde.plasma.volume,io.github.kimodelle.ktakt
hiddenItems=org.kde.plasma.bluetooth
knownItems=org.kde.plasma.clipboard,org.kde.plasma.volume,io.github.kimodelle.ktakt

[Containments][2][Applets][7][Applets][115]
immutability=1
plugin=io.github.kimodelle.ktakt

[Containments][2][Applets][7][Applets][115][Configuration][General]
trayIcon=true
EOF
}

append_section() {
    local parent="$1" id="$2"
    shift 2
    {
        printf '\n[%s][%s]\nimmutability=1\nplugin=io.github.kimodelle.ktakt\n\n' "$parent" "$id"
        if [ "$#" -gt 0 ]; then
            printf '[%s][%s][Configuration][General]\n' "$parent" "$id"
            printf '%s\n' "$@"
        fi
    } >>"$cfg"
}

# ------------------------------------------------------------ tray -> panel
fixture_tray
run defer panel >/dev/null
check "defer writes the marker" '[ "$(cat "$tmp/state/ktakt/placement")" = panel ]'
check "defer installs the session hook" 'hook_present'
run apply >/dev/null
id=$(ktakt_id)
check "applet moved to the panel" 'grep -q "^\[Containments\]\[2\]\[Applets\]\[$id\]$" "$cfg"'
check "one instance after the move" '[ "$(count_roots)" -eq 1 ]'
check "trayIcon false on the panel" 'grep -q "^trayIcon=false$" "$cfg"'
check "plugin removed from extraItems" '! extra_items | grep -qx io.github.kimodelle.ktakt'
check "marker cleared" 'marker_gone'
check "hook stays installed" 'hook_present'

# ------------------------------------------------------------ panel -> tray
printf 'snoozeMinutes=17\n' >>"$cfg"
run defer tray >/dev/null
run apply >/dev/null
check "applet back in the tray" 'grep -q "^\[Containments\]\[2\]\[Applets\]\[7\]\[Applets\]\[$id\]$" "$cfg"'
check "settings travelled" 'grep -q "^snoozeMinutes=17$" "$cfg"'
check "trayIcon true in the tray" 'grep -q "^trayIcon=true$" "$cfg"'
check "extraItems lists KTakt once" '[ "$(extra_items | grep -cx io.github.kimodelle.ktakt)" -eq 1 ]'

# ------------------------------------------------- duplicates are collapsed
fixture_tray
append_section "Containments][2][Applets][7][Applets" 901 "alarmsJson=[{\"h\":7}]"
python3 - "$cfg" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text = re.sub(r"(?m)^extraItems=(.*)$", lambda m: "extraItems=" + m.group(1) + ",io.github.kimodelle.ktakt", text, count=1)
text = re.sub(r"(?m)^hiddenItems=(.*)$", lambda m: "hiddenItems=" + m.group(1) + ",io.github.kimodelle.ktakt", text, count=1)
open(path, "w", encoding="utf-8").write(text)
PY
run defer panel >/dev/null
run apply >/dev/null
check "duplicate sections collapsed" '[ "$(count_roots)" -eq 1 ]'
check "duplicate settings merged" 'grep -qF "alarmsJson=[{\"h\":7}]" "$cfg"'
check "hiddenItems cleared" '! hidden_items | grep -qx io.github.kimodelle.ktakt'

# ------------------------------------------------- asking for the same place
fixture_tray
run defer tray >/dev/null
cp "$cfg" "$tmp/before"
run apply >/dev/null
check "no-op leaves the layout identical" 'diff -q "$tmp/before" "$cfg" >/dev/null'
check "no-op writes no backup" '[ "$(backups)" -eq 0 ]'
check "no-op clears the marker" 'marker_gone'

# ------------------------------------- saved duplicates are cleaned at start
# The applet installs the hook; the next Plasma start applies it with no marker.
fixture_tray
run hook >/dev/null
check "hook mode installs without a marker" 'hook_present && marker_gone'
append_section "Containments][2][Applets][7][Applets" 902 "stopwatchJson=[1,2]"
cp "$cfg" "$tmp/before"
run apply >/dev/null
check "start-time cleanup collapses saved duplicates" '[ "$(count_roots)" -eq 1 ]'
check "start-time cleanup merges their settings" 'grep -q "^stopwatchJson=\[1,2\]$" "$cfg"'
check "start-time cleanup writes a backup" '[ "$(backups)" -eq 1 ]'
check "start-time cleanup clears no marker (there is none)" 'marker_gone'
check "start-time cleanup keeps the hook" 'hook_present'

cp "$cfg" "$tmp/after-first"
run apply >/dev/null
check "second start is a no-op" 'diff -q "$tmp/after-first" "$cfg" >/dev/null'
check "second start adds no backup" '[ "$(backups)" -eq 1 ]'

# A clean layout is never rewritten, even though the hook runs every start.
fixture_tray
run hook >/dev/null
cp "$cfg" "$tmp/before"
run apply >/dev/null
check "clean start leaves the layout untouched" 'diff -q "$tmp/before" "$cfg" >/dev/null'
check "clean start writes no backup" '[ "$(backups)" -eq 0 ]'

# No KTakt in the layout at all: the hook stays, nothing is written.
setup
cat >"$cfg" <<'EOF'
[Containments][2]
plugin=org.kde.panel

[Containments][2][Applets][7]
plugin=org.kde.plasma.systemtray
EOF
run hook >/dev/null
cp "$cfg" "$tmp/before"
run apply >/dev/null
status=$?
check "start with no KTakt succeeds" '[ "$status" -eq 0 ]'
check "start with no KTakt leaves the layout alone" 'diff -q "$tmp/before" "$cfg" >/dev/null'
check "start with no KTakt keeps the hook" 'hook_present'

# The hook must work when no marker ever created the state directory.
fixture_tray
run hook >/dev/null
append_section "Containments][2][Applets][7][Applets" 905 "snoozeMinutes=9"
rm -rf "$tmp/state"
env XDG_CONFIG_HOME="$tmp" XDG_STATE_HOME="$tmp/state" XDG_RUNTIME_DIR="$tmp" \
    KTAKT_PLACEMENT_FORCE=1 sh "$tmp/plasma-workspace/env/ktakt-placement.sh"
status=$?
check "hook runs without a state directory" '[ "$status" -eq 0 ] && [ "$(count_roots)" -eq 1 ]'
check "hook creates its log directory" '[ -d "$tmp/state/ktakt" ]'

# --------------------------------------------------------- desktop only
fixture_desktop() {
    setup
    cat >"$cfg" <<'EOF'
[Containments][1]
activityId=78b09966-59e0-4506-ad9a-140cae783f24
formfactor=0
lastScreen=0
location=0
plugin=org.kde.plasma.folder

[Containments][1][Applets][5]
immutability=1
plugin=io.github.kimodelle.ktakt

[Containments][1][Applets][5][Configuration][General]
snoozeMinutes=17
EOF
}

fixture_desktop
run defer panel >/dev/null
run apply >/dev/null
status=$?
check "desktop-only: panel target does not move it" 'grep -q "^\[Containments\]\[1\]\[Applets\]\[5\]$" "$cfg"'
check "desktop-only: apply succeeds" '[ "$status" -eq 0 ]'
check "desktop-only: switch follows the place" 'grep -q "^trayIcon=false$" "$cfg"'
check "desktop-only: one instance" '[ "$(count_roots)" -eq 1 ]'
check "desktop-only: settings kept" 'grep -q "^snoozeMinutes=17$" "$cfg"'
check "desktop-only: marker cleared, hook kept" 'marker_gone && hook_present'

fixture_desktop
cp "$cfg" "$tmp/before"
run defer tray >/dev/null
run apply >/dev/null
status=$?
check "desktop-only: tray target fails cleanly" '[ "$status" -eq 2 ]'
check "desktop-only: tray target leaves layout alone" 'diff -q "$tmp/before" "$cfg" >/dev/null'
check "desktop-only: tray target clears the marker" 'marker_gone && hook_present'

# ------------------------------------------------------------ second panel
setup
cat >"$cfg" <<'EOF'
[Containments][2]
activityId=
formfactor=2
lastScreen=0
location=4
plugin=org.kde.panel

[Containments][2][Applets][7]
activityId=
formfactor=0
location=0
plugin=org.kde.plasma.systemtray

[Containments][2][Applets][7][General]
extraItems=org.kde.plasma.volume

[Containments][40]
activityId=
formfactor=2
lastScreen=0
location=4
plugin=org.kde.panel

[Containments][40][Applets][50]
immutability=1
plugin=io.github.kimodelle.ktakt

[Containments][40][Applets][50][Configuration][General]
snoozeMinutes=17
EOF
run defer tray >/dev/null
run apply >/dev/null
check "second panel: applet moved into the tray" 'grep -q "^\[Containments\]\[2\]\[Applets\]\[7\]\[Applets\]\[50\]$" "$cfg"'
check "second panel: old panel is empty" '! grep -q "^\[Containments\]\[40\]\[Applets\]\[50\]$" "$cfg"'
check "second panel: settings survived" 'grep -q "^snoozeMinutes=17$" "$cfg"'
check "second panel: extraItems lists it once" '[ "$(extra_items | grep -cx io.github.kimodelle.ktakt)" -eq 1 ]'
run defer panel >/dev/null
run apply >/dev/null
check "second panel: return lands on the tray's panel" 'grep -q "^\[Containments\]\[2\]\[Applets\]\[50\]$" "$cfg"'
check "second panel: tray section gone" '! grep -q "Applets\]\[7\]\[Applets\]\[50\]" "$cfg"'
check "second panel: extraItems cleared" '! extra_items | grep -qx io.github.kimodelle.ktakt'

# ------------------------------------------------- tray holds no KTakt yet
fixture_tray
run defer panel >/dev/null
run apply >/dev/null
check "tray-without-ktakt: precondition" '! grep -B2 "^plugin=io.github.kimodelle.ktakt$" "$cfg" | grep -q "Applets\]\[7\]\[Applets\]"'
run defer tray >/dev/null
run apply >/dev/null
check "tray-without-ktakt: applet moved into the tray" 'grep -B2 "^plugin=io.github.kimodelle.ktakt$" "$cfg" | grep -q "Applets\]\[7\]\[Applets\]"'
check "tray-without-ktakt: extraItems added" '[ "$(extra_items | grep -cx io.github.kimodelle.ktakt)" -eq 1 ]'

# The same, but the tray applet has no General group yet.
setup
cat >"$cfg" <<'EOF'
[Containments][2]
activityId=
formfactor=2
lastScreen=0
location=4
plugin=org.kde.panel

[Containments][2][Applets][7]
activityId=
formfactor=0
location=0
plugin=org.kde.plasma.systemtray

[Containments][2][Applets][115]
immutability=1
plugin=io.github.kimodelle.ktakt

[Containments][2][Applets][115][Configuration][General]
trayIcon=false
EOF
check "tray-without-general: precondition" '! grep -q "^\[Containments\]\[2\]\[Applets\]\[7\]\[General\]$" "$cfg"'
run defer tray >/dev/null
run apply >/dev/null
check "tray-without-general: applet moved into the tray" 'grep -B2 "^plugin=io.github.kimodelle.ktakt$" "$cfg" | grep -q "Applets\]\[7\]\[Applets\]"'
check "tray-without-general: General group created with extraItems" '[ "$(extra_items | grep -cx io.github.kimodelle.ktakt)" -eq 1 ]'

# A stale extraItems entry while KTakt sits on the panel is cleared.
fixture_tray
run defer panel >/dev/null
run apply >/dev/null
python3 - "$cfg" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text = re.sub(r"(?m)^extraItems=(.*)$", lambda m: "extraItems=" + m.group(1) + ",io.github.kimodelle.ktakt", text, count=1)
open(path, "w", encoding="utf-8").write(text)
PY
check "stale extraItems: precondition" 'extra_items | grep -qx io.github.kimodelle.ktakt'
run defer panel >/dev/null
run apply >/dev/null
check "stale extraItems: cleared" '! extra_items | grep -qx io.github.kimodelle.ktakt'

printf '\nRESULT pass=%d fail=%d\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
