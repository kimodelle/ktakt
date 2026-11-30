/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

Item {
    id: icon

    property string kind: "clock"
    property color color: "white"

    implicitWidth: 22
    implicitHeight: 22

    onColorChanged: canvas.requestPaint()
    onKindChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            var ctx = getContext("2d");
            var w = canvas.width;
            var h = canvas.height;
            ctx.clearRect(0, 0, w, h);
            var cx = w / 2;
            var cy = h / 2;
            var r = Math.min(w, h) * 0.3;
            var lw = Math.max(1.3, Math.min(w, h) * 0.085);

            ctx.strokeStyle = icon.color;
            ctx.fillStyle = icon.color;
            ctx.lineWidth = lw;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";

            function circle(x, y, radius) {
                ctx.beginPath();
                ctx.arc(x, y, radius, 0, Math.PI * 2);
                ctx.stroke();
            }

            if (icon.kind === "alarm") {
                circle(cx, cy + r * 0.18, r * 0.92);
                ctx.beginPath();
                ctx.arc(cx - r * 0.82, cy - r * 0.78, r * 0.42, Math.PI * 0.85, Math.PI * 1.85);
                ctx.stroke();
                ctx.beginPath();
                ctx.arc(cx + r * 0.82, cy - r * 0.78, r * 0.42, Math.PI * 1.15, Math.PI * 2.15);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(cx, cy + r * 0.18 - r * 0.46);
                ctx.lineTo(cx, cy + r * 0.18);
                ctx.lineTo(cx + r * 0.36, cy + r * 0.18 + r * 0.24);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(cx - r * 0.55, cy + r * 1.12);
                ctx.lineTo(cx - r * 0.85, cy + r * 1.42);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(cx + r * 0.55, cy + r * 1.12);
                ctx.lineTo(cx + r * 0.85, cy + r * 1.42);
                ctx.stroke();
            } else if (icon.kind === "timer") {
                circle(cx, cy + r * 0.2, r * 0.86);
                ctx.beginPath();
                ctx.moveTo(cx, cy + r * 0.2);
                ctx.lineTo(cx + r * 0.32, cy - r * 0.2);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(cx - r * 0.42, cy - r * 0.92);
                ctx.lineTo(cx + r * 0.42, cy - r * 0.92);
                ctx.stroke();
            } else if (icon.kind === "stopwatch") {
                circle(cx, cy + r * 0.24, r * 0.8);
                ctx.beginPath();
                ctx.moveTo(cx, cy + r * 0.24);
                ctx.lineTo(cx, cy - r * 0.32);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(cx - r * 0.28, cy - r * 0.82);
                ctx.lineTo(cx + r * 0.28, cy - r * 0.82);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(cx + r * 0.68, cy - r * 0.36);
                ctx.lineTo(cx + r * 0.92, cy - r * 0.6);
                ctx.stroke();
            } else {
                circle(cx, cy, r * 1.02);
                ctx.beginPath();
                ctx.moveTo(cx, cy - r * 0.62);
                ctx.lineTo(cx, cy);
                ctx.lineTo(cx + r * 0.48, cy + r * 0.28);
                ctx.stroke();
            }
        }
    }
}
