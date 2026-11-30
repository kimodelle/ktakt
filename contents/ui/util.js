/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

.pragma library

// A library script cannot call the QML i18n() functions itself, so the applet
// hands them in once at startup and every string below goes through them.
var translate = null;

function setTranslator(fn) {
    translate = fn || null;
}

function tr(text, arg1, arg2) {
    if (!translate) {
        if (arg2 !== undefined) {
            return String(text).replace("%1", arg1).replace("%2", arg2);
        }
        if (arg1 !== undefined) {
            return String(text).replace("%1", arg1);
        }
        return text;
    }
    return translate(text, arg1, arg2);
}

function pad2(n) {
    n = Math.floor(n);
    return n < 10 ? "0" + n : "" + n;
}

// Cities offered by the clock pickers. "city" is the canonical name stored in
// the settings and matched against the saved clocks; "label" is what the
// interface shows, translated in the catalog so the saved value stays the same
// whatever the interface language is.
function worldCities() {
    return [
        { city: "Berlin", zone: "Europe/Berlin", label: tr("Berlin") },
        { city: "London", zone: "Europe/London", label: tr("London") },
        { city: "Paris", zone: "Europe/Paris", label: tr("Paris") },
        { city: "Madrid", zone: "Europe/Madrid", label: tr("Madrid") },
        { city: "Rome", zone: "Europe/Rome", label: tr("Rome") },
        { city: "Moscow", zone: "Europe/Moscow", label: tr("Moscow") },
        { city: "Istanbul", zone: "Europe/Istanbul", label: tr("Istanbul") },
        { city: "New York", zone: "America/New_York", label: tr("New York") },
        { city: "Chicago", zone: "America/Chicago", label: tr("Chicago") },
        { city: "Denver", zone: "America/Denver", label: tr("Denver") },
        { city: "Los Angeles", zone: "America/Los_Angeles", label: tr("Los Angeles") },
        { city: "Toronto", zone: "America/Toronto", label: tr("Toronto") },
        { city: "Mexico City", zone: "America/Mexico_City", label: tr("Mexico City") },
        { city: "São Paulo", zone: "America/Sao_Paulo", label: tr("São Paulo") },
        { city: "Buenos Aires", zone: "America/Argentina/Buenos_Aires", label: tr("Buenos Aires") },
        { city: "Honolulu", zone: "Pacific/Honolulu", label: tr("Honolulu") },
        { city: "Cairo", zone: "Africa/Cairo", label: tr("Cairo") },
        { city: "Lagos", zone: "Africa/Lagos", label: tr("Lagos") },
        { city: "Johannesburg", zone: "Africa/Johannesburg", label: tr("Johannesburg") },
        { city: "Dubai", zone: "Asia/Dubai", label: tr("Dubai") },
        { city: "Karachi", zone: "Asia/Karachi", label: tr("Karachi") },
        { city: "Mumbai", zone: "Asia/Kolkata", label: tr("Mumbai") },
        { city: "Dhaka", zone: "Asia/Dhaka", label: tr("Dhaka") },
        { city: "Bangkok", zone: "Asia/Bangkok", label: tr("Bangkok") },
        { city: "Jakarta", zone: "Asia/Jakarta", label: tr("Jakarta") },
        { city: "Singapore", zone: "Asia/Singapore", label: tr("Singapore") },
        { city: "Hong Kong", zone: "Asia/Hong_Kong", label: tr("Hong Kong") },
        { city: "Beijing", zone: "Asia/Shanghai", label: tr("Beijing") },
        { city: "Tokyo", zone: "Asia/Tokyo", label: tr("Tokyo") },
        { city: "Seoul", zone: "Asia/Seoul", label: tr("Seoul") },
        { city: "Sydney", zone: "Australia/Sydney", label: tr("Sydney") },
        { city: "Auckland", zone: "Pacific/Auckland", label: tr("Auckland") }
    ];
}

// Label for a saved clock name: catalog cities follow the interface language,
// a name the user typed is shown exactly as entered.
function cityLabel(name) {
    if (!name) {
        return "";
    }
    var cities = worldCities();
    for (var i = 0; i < cities.length; ++i) {
        if (cities[i].city === name) {
            return cities[i].label;
        }
    }
    return name;
}

// Reverse lookup, so typing a translated city name in the rename field still
// saves the canonical name.
function canonicalCity(text) {
    var name = String(text || "").trim();
    var cities = worldCities();
    for (var i = 0; i < cities.length; ++i) {
        if (cities[i].city === name || cities[i].label === name) {
            return cities[i].city;
        }
    }
    return name;
}

function localePattern() {
    if (typeof Qt !== "undefined" && Qt.locale) {
        try {
            return Qt.locale().timeFormat(1);
        } catch (e) {
            return "HH:mm";
        }
    }
    return "HH:mm";
}

// "system" follows the locale, "12" and "24" are explicit user choices
// configured in the applet settings.
var timeFormatOverride = "system";

function setTimeFormat(value) {
    timeFormatOverride = value === "12" || value === "24" ? value : "system";
}

function is24Hour() {
    if (timeFormatOverride === "24") {
        return true;
    }
    if (timeFormatOverride === "12") {
        return false;
    }
    var pattern = localePattern();
    return pattern.indexOf("a") < 0 && pattern.indexOf("A") < 0;
}

function formatClock(hours, minutes) {
    if (is24Hour()) {
        return pad2(hours) + ":" + pad2(minutes);
    }
    var h = hours % 12;
    if (h === 0) {
        h = 12;
    }
    // Always four digits so the clock does not jump in width.
    return pad2(h) + ":" + pad2(minutes);
}

function meridiem(hours) {
    return hours < 12 ? "AM" : "PM";
}

function clockWithSeconds(date) {
    var h = date.getHours();
    var m = date.getMinutes();
    var s = date.getSeconds();
    if (is24Hour()) {
        return pad2(h) + ":" + pad2(m) + ":" + pad2(s);
    }
    var hh = h % 12;
    if (hh === 0) {
        hh = 12;
    }
    return hh + ":" + pad2(m) + ":" + pad2(s);
}

function dayNames() {
    var names = [];
    for (var i = 0; i < 7; ++i) {
        var name = "";
        try {
            name = Qt.locale().dayName(i, 1);
            if (name.length > 2) {
                name = name.substring(0, 2);
            }
        } catch (e) {
            name = "";
        }
        if (!name) {
            name = ["S", "M", "T", "W", "T", "F", "S"][i];
        }
        names.push(name);
    }
    return names;
}

function repeatSummary(days) {
    if (!days || days.length === 0) {
        return tr("Once");
    }
    if (days.length === 7) {
        return tr("Every day");
    }
    var sorted = days.slice(0).sort(function (a, b) {
        return a - b;
    });
    if (sorted.join(",") === "1,2,3,4,5") {
        return tr("Weekdays");
    }
    if (sorted.join(",") === "0,6") {
        return tr("Weekends");
    }
    var names = dayNames();
    var out = [];
    for (var i = 0; i < sorted.length; ++i) {
        out.push(names[sorted[i]]);
    }
    return out.join(", ");
}

function nextAlarmDate(alarm, now) {
    var time = new Date(now.getFullYear(), now.getMonth(), now.getDate(), alarm.hour, alarm.minute, 0, 0);
    if (alarm.days && alarm.days.length > 0) {
        for (var i = 0; i < 8; ++i) {
            var candidate = new Date(time.getTime() + i * 86400000);
            if (alarm.days.indexOf(candidate.getDay()) >= 0 && candidate.getTime() > now.getTime()) {
                return candidate;
            }
        }
        return null;
    }
    if (time.getTime() <= now.getTime()) {
        time = new Date(time.getTime() + 86400000);
    }
    return time;
}

function gapText(ms) {
    var mins = Math.round(ms / 60000);
    if (mins <= 0) {
        return tr("less than a minute");
    }
    if (mins < 60) {
        return tr("%1 min", mins);
    }
    var hours = Math.floor(mins / 60);
    var rest = mins % 60;
    return tr("%1 hr", hours) + (rest > 0 ? " " + tr("%1 min", rest) : "");
}

function nextAlarmText(list, now) {
    if (!list || list.length === 0) {
        return "";
    }
    var best = null;
    for (var i = 0; i < list.length; ++i) {
        var alarm = list[i];
        if (!alarm.enabled) {
            continue;
        }
        var date = nextAlarmDate(alarm, now);
        if (!date) {
            continue;
        }
        if (!best || date.getTime() < best.getTime()) {
            best = date;
        }
    }
    if (!best) {
        return "";
    }
    return tr("Alarm in %1", gapText(best.getTime() - now.getTime()));
}

function repeatSecondsText(seconds) {
    var value = Number(seconds);
    if (!isFinite(value) || value <= 0) {
        value = 1;
    }
    if (value % 1 === 0) {
        return value + "s";
    }
    return value.toFixed(1) + "s";
}

function fileName(path) {
    if (!path) {
        return "";
    }
    var parts = String(path).split("/");
    var base = parts[parts.length - 1];
    var dot = base.lastIndexOf(".");
    return dot > 0 ? base.substring(0, dot) : base;
}

function prettyName(path) {
    var name = fileName(path).replace(/[-_]+/g, " ").trim();
    if (name.length === 0) {
        return tr("Sound");
    }
    return name.charAt(0).toUpperCase() + name.substring(1);
}

function soundSummary(config) {
    if (!config || !config.path) {
        return tr("No sound selected");
    }
    var name = config.name && config.name.length > 0 ? config.name : fileName(config.path);
    if (config.kind === "file") {
        if (config.indefinite) {
            return tr("%1 · loops until Stop or Snooze", name);
        }
        var plays = Math.max(1, Math.round(Number(config.plays) || 1));
        return name + " · " + (plays === 1 ? tr("plays once") : tr("plays %1 times", plays));
    }
    return tr("%1 · repeats every %2", name, repeatSecondsText(config.repeat));
}

function timerText(ms, forceHours) {
    var total = Math.max(0, Math.round(ms / 1000));
    var h = Math.floor(total / 3600);
    var m = Math.floor(total / 60) % 60;
    var s = total % 60;
    if (h > 0 || forceHours) {
        return pad2(h) + ":" + pad2(m) + ":" + pad2(s);
    }
    return pad2(m) + ":" + pad2(s);
}

function stopwatchText(ms) {
    var total = Math.max(0, ms);
    var hours = Math.floor(total / 3600000);
    var mins = Math.floor(total / 60000) % 60;
    var secs = Math.floor(total / 1000) % 60;
    var centis = Math.floor(total / 10) % 100;
    var main = hours > 0 ? hours + ":" + pad2(mins) + ":" + pad2(secs) : pad2(mins) + ":" + pad2(secs);
    return main + "." + pad2(centis);
}

function toFileUrl(path) {
    if (!path) {
        return "";
    }
    var parts = String(path).split("/");
    for (var i = 0; i < parts.length; ++i) {
        parts[i] = encodeURIComponent(parts[i]);
    }
    return "file://" + parts.join("/");
}

function clone(object) {
    try {
        return JSON.parse(JSON.stringify(object));
    } catch (e) {
        return object;
    }
}

// QML turns the Plasma clock's QDateTime into a JS Date and loses its timezone,
// so formatting it shows local time. Derive the zone's wall clock from the
// current local time and the zone's UTC offset instead.
function parseUtcOffsetMinutes(text) {
    var match = String(text || "").match(/([+-])\s*(\d{1,2})(?::?(\d{2}))?/);
    if (!match) {
        return 0;
    }
    var sign = match[1] === "-" ? -1 : 1;
    var hours = parseInt(match[2], 10) || 0;
    var minutes = parseInt(match[3] || "0", 10) || 0;
    return sign * (hours * 60 + minutes);
}

function zoneDate(now, offsetText) {
    var zoneMinutes = parseUtcOffsetMinutes(offsetText);
    var localMinutes = -now.getTimezoneOffset();
    return new Date(now.getTime() + (zoneMinutes - localMinutes) * 60000);
}

function formatZoneTime(now, offsetText) {
    var date = zoneDate(now, offsetText);
    return formatClock(date.getHours(), date.getMinutes());
}

function zoneDayLabel(dateTime, now) {
    var a = new Date(dateTime.getFullYear(), dateTime.getMonth(), dateTime.getDate());
    var b = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    var diff = Math.round((a.getTime() - b.getTime()) / 86400000);
    if (diff === 0) {
        return tr("Today");
    }
    if (diff === 1) {
        return tr("Tomorrow");
    }
    if (diff === -1) {
        return tr("Yesterday");
    }
    return "";
}
