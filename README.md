# KTakt — Plasma 6 widget

An Android-Clock-style applet for KDE Plasma 6: alarms, world clocks, timers
and stopwatches in one popup, plus a full clock face for the desktop. Each instance has its own settings so each can have different alarms.

## Screenshots

| Clock face | Alarm | Clocks | Timer | Stopwatch |
|:---:|:---:|:---:|:---:|:---:|
| <img src="screenshots/clock.png" width="180" alt="Analogue clock face with a Functions button"> | <img src="screenshots/alarm-editor.png" width="180" alt="Alarm editor with time wheels, weekday repeats, name and sound"> | <img src="screenshots/clock-cities.png" width="180" alt="Home clock with a list of world clocks"> | <img src="screenshots/timer.png" width="180" alt="Timer with keypad, duration ring and sound picker"> | <img src="screenshots/stopwatch.png" width="180" alt="Three stopwatches with start, reset and lap controls"> |

## Install

Download **[ktakt-1.2.12.plasmoid](https://github.com/kimodelle/ktakt/releases/download/v1.2.12/ktakt-1.2.12.plasmoid)**
from the [latest release](https://github.com/kimodelle/ktakt/releases/latest), then
use **Add Widgets → Get New Widgets → Install Widget From Local File** and add
**KTakt** to a panel or the desktop.

From a source checkout:

```sh
kpackagetool6 --type Plasma/Applet --install .
```

Update an existing install after pulling changes:

```sh
kpackagetool6 --type Plasma/Applet --upgrade .
```

Remove it:

```sh
make uninstall
```

`make uninstall` also deletes the session-start hook and the pending-move
marker a deferred panel/tray move would leave behind. Removing the package by
hand instead:

```sh
kpackagetool6 --type Plasma/Applet --remove io.github.kimodelle.ktakt
rm -f ~/.config/plasma-workspace/env/ktakt-placement.sh
rm -rf ~/.local/state/ktakt
```

## Features

- **Alarms** — named alarms with weekday repeats, snooze, and a sound of your
  choice: any installed system notification sound, or an mp3/mp4 file played a
  set number of times or until you stop it.
- **Clocks** — a home clock (Berlin by default) and as many world clocks as you
  like, with rename, remove and reorder. The desktop face can show a different
  city than the Clock tab.
- **Timers** — several labeled timers at once, or a single-timer mode. Each
  timer keeps its own label and finish sound.
- **Stopwatch** — up to three labeled stopwatches.
- **Face** — digital or analogue, in 12-hour, 24-hour or system format.
- **Panel, desktop and system tray** — a compact panel clock whose tooltip
  shows the time, the next alarm and running timers; a desktop widget with a
  FUNCTIONS menu; and a system tray icon (toggle it under General settings)
  that opens the full app without the desktop clock face. Switching the toggle
  moves the widget between the panel and the tray; the move is applied the next
  time Plasma starts, so the running shell is never restarted and an open
  settings window stays put. Right-click menus open Alarms, Timer, Stopwatch
  and the clock face.

Alarms, timers, stopwatches and world clocks are stored in the applet's Plasma
configuration, so they survive restarts and go away only when the widget is
removed.

## Requirements

- KDE Plasma 6.0 or newer (Qt 6, KF6)
- `kpackagetool6`, shipped with Plasma
- `python3` and GNU gettext, for the translation check and `make i18n`

## Configuration

Right-click the widget → **Configure KTakt…**:

- **Time format**: system default, 12-hour or 24-hour.
- **Front clock**: which city the desktop face shows.
- **Clock face**: digital or analogue.
- **Show KTakt in the system tray**: move the widget between the panel and the
  tray. The move is applied the next time Plasma starts (log out and back in);
  until then the widget stays where it is and keeps working. Leftover
  duplicate sections are merged into the kept instance and removed at the next
  Plasma start, so the layout always ends up with one KTakt.
- **Alarms / Timer**: snooze length, ring volume and the default timer sound.

The clock icon can also live in the notification area; Plasma lists it under
**System Tray Settings → Entries**.

## Development

The QML can be linted and tried without installing:

```sh
# QML lint and the translation check (both run before a release package)
make check

# Render the app pages to /tmp/plasma-clock-*.png
QT_QPA_PLATFORM=offscreen qml6 dev/preview.qml

# Behaviour checks (prints RESULT failures=0 when everything passes)
QT_QPA_PLATFORM=offscreen qml6 dev/behavior.qml

# Placement helper checks on throwaway layouts (prints RESULT pass=<n> fail=0)
bash dev/placement-check.sh
```

`make package` builds `dist/ktakt-<version>.plasmoid` for a release.

## Translations

KTakt ships a German translation (`translate/de.po`). The compiled catalogs are
bundled in the widget at
`contents/locale/<lang>/LC_MESSAGES/plasma_applet_io.github.kimodelle.ktakt.mo`, which
is where Plasma looks for an applet's own translations, so they work from a
checkout install and from a `.plasmoid` file alike.

Every user-visible string goes through `i18n()` (or `i18np()` for counts), and
so do the world-clock city names: the settings keep the canonical English name
and the time zone, while the picker, the clock list and the desktop face show
the catalog's label (Moscow → Moskau, Beijing → Peking). Qt's own date, weekday
and time formatting follows the system locale.

After changing strings, rebuild the template and the catalogs (needs gettext):

```sh
make i18n
```

That (`translate/build.sh`) extracts the messages into `translate/ktakt.pot`,
merges them into each `translate/*.po`, and compiles the `.mo` files into
`contents/locale/`. The
build stops before compiling anything if a catalog has an untranslated or fuzzy
message, so a new English string cannot reach a release with a translation that
silently lacks it — a newly added language has to be complete before this
succeeds.

`make check` runs `dev/translation-check.py`, which fails when a message is
untranslated or fuzzy, when a placeholder (`%1`, `%2`, …) is lost or invented,
when a source string is missing from a catalog, or when `translate/ktakt.pot` is
older than the sources — so a translation regression cannot reach a package:

```sh
python3 dev/translation-check.py
```

To add a language, copy the template and translate it:

```sh
cp translate/ktakt.pot translate/fr.po
# edit translate/fr.po, then:
make i18n
```

## Credits

Created and maintained by kimodelle.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
