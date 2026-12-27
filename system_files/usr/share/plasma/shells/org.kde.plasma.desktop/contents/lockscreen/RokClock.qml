/*
    ROK OS lock screen clock (ROK Glass, 2026-12-15): large light time, the day and date below and a
    violet-to-cyan light line, like a Windows lock screen but in the ROK look.
    SPDX-FileCopyrightText: 2026 ROK IT Enterprise SRL
    SPDX-License-Identifier: GPL-3.0-or-later
*/
import QtQuick
import QtQuick.Layouts

import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: root

    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software
    spacing: Kirigami.Units.smallSpacing

    PlasmaComponents3.Label {
        // Short time without seconds; "AM/PM" only where the region uses it.
        text: Qt.formatTime(timeSource.dateTime, Qt.locale(), Locale.ShortFormat)
        textFormat: Text.PlainText
        style: root.softwareRendering ? Text.Outline : Text.Normal
        styleColor: root.softwareRendering ? Kirigami.Theme.backgroundColor : "transparent"
        font.family: "Inter"
        font.pointSize: Math.round(Kirigami.Theme.defaultFont.pointSize * 9)
        font.weight: Font.Light
        font.letterSpacing: -2.0
        font.features: Object.assign({}, Kirigami.Theme.defaultFont.features, { "tnum": 1 })
        renderType: Text.NativeRendering
        Layout.alignment: Qt.AlignHCenter
    }
    PlasmaComponents3.Label {
        text: Qt.formatDate(timeSource.dateTime, "dddd, MMMM d")
        textFormat: Text.PlainText
        style: root.softwareRendering ? Text.Outline : Text.Normal
        styleColor: root.softwareRendering ? Kirigami.Theme.backgroundColor : "transparent"
        font.family: "Inter"
        font.pointSize: Math.round(Kirigami.Theme.defaultFont.pointSize * 2.2)
        renderType: Text.NativeRendering
        Layout.alignment: Qt.AlignHCenter
    }
    // ROK Glass light line.
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Kirigami.Units.largeSpacing
        Layout.preferredWidth: Kirigami.Units.gridUnit * 10
        Layout.preferredHeight: 2
        radius: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.25; color: "#968ae0" }
            GradientStop { position: 0.75; color: "#57d3f0" }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    PlasmaClock.Clock {
        id: timeSource
        trackSeconds: false
    }
}
