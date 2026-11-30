/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

import org.kde.kirigami as Kirigami

import "util.js" as Util

Item {
    id: clock

    property var engine: null
    // Empty means local time; otherwise a UTC offset such as "UTC+01:00".
    property string timeZoneOffset: ""
    property color dialColor: Kirigami.Theme.textColor
    property color accentColor: Kirigami.Theme.highlightColor

    // Tick once a second, aligned to the wall-clock second so the second hand
    // steps from mark to mark instead of sweeping.
    Timer {
        id: ticker
        interval: 1000
        repeat: true
        running: clock.visible
        triggeredOnStart: true
        onTriggered: {
            canvas.requestPaint();
            var delay = 1000 - (Date.now() % 1000);
            ticker.interval = delay === 0 ? 1000 : delay;
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            var size = Math.min(width, height);
            if (size <= 4) {
                ctx.clearRect(0, 0, width, height);
                return;
            }
            var cx = width / 2;
            var cy = height / 2;
            var radius = size / 2 - size * 0.03;
            var color = clock.dialColor;
            ctx.clearRect(0, 0, width, height);

            ctx.beginPath();
            ctx.arc(cx, cy, radius, 0, Math.PI * 2);
            ctx.fillStyle = Qt.rgba(color.r, color.g, color.b, 0.05);
            ctx.fill();
            ctx.lineWidth = Math.max(1, size * 0.012);
            ctx.strokeStyle = Qt.rgba(color.r, color.g, color.b, 0.25);
            ctx.stroke();

            for (var i = 0; i < 60; ++i) {
                var tickAngle = i * Math.PI / 30 - Math.PI / 2;
                var major = i % 5 === 0;
                var inner = major ? 0.82 : 0.885;
                ctx.beginPath();
                ctx.moveTo(cx + Math.cos(tickAngle) * radius * inner, cy + Math.sin(tickAngle) * radius * inner);
                ctx.lineTo(cx + Math.cos(tickAngle) * radius * 0.94, cy + Math.sin(tickAngle) * radius * 0.94);
                ctx.lineWidth = Math.max(1, size * (major ? 0.016 : 0.008));
                ctx.strokeStyle = Qt.rgba(color.r, color.g, color.b, major ? 0.75 : 0.35);
                ctx.lineCap = "round";
                ctx.stroke();
            }

            var date = clock.timeZoneOffset.length > 0
                ? Util.zoneDate(new Date(), clock.timeZoneOffset)
                : new Date();
            var seconds = date.getSeconds();
            var hourAngle = ((date.getHours() % 12) + date.getMinutes() / 60) * 30;
            var minuteAngle = (date.getMinutes() + seconds / 60) * 6;
            var secondAngle = seconds * 6;

            function drawHand(degrees, length, thickness, handColor) {
                var angle = degrees * Math.PI / 180 - Math.PI / 2;
                ctx.beginPath();
                ctx.moveTo(cx - Math.cos(angle) * radius * 0.07, cy - Math.sin(angle) * radius * 0.07);
                ctx.lineTo(cx + Math.cos(angle) * radius * length, cy + Math.sin(angle) * radius * length);
                ctx.lineWidth = Math.max(1.5, size * thickness);
                ctx.lineCap = "round";
                ctx.strokeStyle = handColor;
                ctx.stroke();
            }

            drawHand(hourAngle, 0.5, 0.045, Qt.rgba(color.r, color.g, color.b, 0.95));
            drawHand(minuteAngle, 0.74, 0.032, Qt.rgba(color.r, color.g, color.b, 0.95));

            var accent = clock.accentColor;
            drawHand(secondAngle, 0.8, 0.014, Qt.rgba(accent.r, accent.g, accent.b, 0.95));

            ctx.beginPath();
            ctx.arc(cx, cy, Math.max(2, size * 0.022), 0, Math.PI * 2);
            ctx.fillStyle = accent;
            ctx.fill();
        }

    }
}
