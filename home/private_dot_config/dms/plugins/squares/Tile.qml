// Copyright (c) 2026 Paul Owen
// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import qs.Modules.Plugins
import "."

// One 62px tile: label top left, value bottom right, history bars behind.
DesktopPluginComponent {
    id: root

    // `max` is the reading that fills the tile, as in the Rainmeter originals.
    readonly property var stats: ({
            cpu: { label: "CPU", unit: "%", max: 100, decimals: 0 },
            ram: { label: "RAM", unit: "%", max: 100, decimals: 0 },
            cpu_temp: { label: "CPU TEMP", unit: "C", max: 100, decimals: 1 },
            cpu_power: { label: "CPU PWR", unit: "W", max: 150, decimals: 1 },
            gpu: { label: "GPU", unit: "%", max: 100, decimals: 0 },
            gpu_temp: { label: "GPU TEMP", unit: "C", max: 110, decimals: 1 },
            gpu_power: { label: "GPU PWR", unit: "W", max: 300, decimals: 1 },
            coolant: { label: "H2O TEMP", unit: "C", max: 75, decimals: 1 },
            pump_power: { label: "PUMP PWR", unit: "W", max: 12, decimals: 3 }
        })
    readonly property string statId: pluginData?.stat ?? "cpu"
    readonly property var stat: stats[statId] ?? stats.cpu
    readonly property var value: Stats.latest[statId] ?? null
    readonly property var history: Stats.history[statId] ?? []

    readonly property real defaultWidth: 62
    readonly property real defaultHeight: 62
    minWidth: 62
    minHeight: 62

    component Caption: Text {
        x: 4
        width: parent.width - 8
        color: "#ccffffff"
        font.family: "Code Bold"
        font.pixelSize: 11 // 8pt at 96 dpi
        style: Text.Raised
        styleColor: "#80000000"
    }

    Rectangle {
        anchors.fill: parent
        color: "#17ffffff"
        border.color: "#ccffffff"
        border.width: 1

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 1

            Repeater {
                model: root.history

                Rectangle {
                    required property real modelData
                    anchors.bottom: parent.bottom
                    width: 2
                    height: Math.round(Math.max(0, Math.min(1, modelData / root.stat.max)) * 60)
                    color: "#3dffffff"
                }
            }
        }

        Caption {
            y: 5
            text: root.stat.label
        }

        Caption {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 5
            horizontalAlignment: Text.AlignRight
            text: root.value === null ? "--" : root.value.toFixed(root.stat.decimals) + root.stat.unit
        }
    }
}
