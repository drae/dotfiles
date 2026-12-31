// Copyright (c) 2026 Paul Owen
// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import Quickshell
import qs.Modules.Plugins

// time | day, with weekday over month. Fixed-width slots, so the divider stays put as digits change.
DesktopPluginComponent {
    id: root

    readonly property real factor: 1.25 // 1 is the size on the Windows desktop
    readonly property color bright: "#ccffffff"
    readonly property real defaultWidth: 540
    readonly property real defaultHeight: 100
    minWidth: 540
    minHeight: 100

    function px(n) {
        return Math.round(n * factor);
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    component Big: Text {
        color: root.bright
        font.family: "Montserrat"
        font.weight: Font.ExtraLight
        font.pixelSize: root.px(64)
        height: root.height
        verticalAlignment: Text.AlignVCenter
    }

    component Small: Text {
        font.family: "Montserrat"
        font.weight: Font.Light
        font.pixelSize: root.px(25)
        font.capitalization: Font.AllUppercase
        height: root.px(28)
        verticalAlignment: Text.AlignVCenter
    }

    Big {
        width: root.px(190)
        horizontalAlignment: Text.AlignRight
        text: Qt.formatDateTime(clock.date, "HH:mm")
    }

    Rectangle {
        x: root.px(227)
        anchors.verticalCenter: parent.verticalCenter
        width: root.px(4)
        height: root.px(78)
        color: root.bright
    }

    Big {
        x: root.px(269)
        text: Qt.formatDateTime(clock.date, "dd")
    }

    Column {
        x: root.px(359)
        anchors.verticalCenter: parent.verticalCenter

        Small {
            color: root.bright
            text: Qt.formatDateTime(clock.date, "ddd")
        }

        Small {
            color: "#80ffffff"
            text: Qt.formatDateTime(clock.date, "MMM")
        }
    }
}
