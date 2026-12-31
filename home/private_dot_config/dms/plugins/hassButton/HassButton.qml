// Copyright (c) 2026 Paul Owen
// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import Quickshell
import qs.Modules.Plugins

PluginComponent {
    id: root

    pillClickAction: () => Quickshell.execDetached(["sh", "-c", "exec ~/.local/bin/hass-dashboard"])

    horizontalBarPill: Component {
        Image {
            source: Qt.resolvedUrl("home-assistant-logo.svg")
            sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
            width: root.iconSize
            height: root.iconSize
        }
    }
    verticalBarPill: horizontalBarPill
}
