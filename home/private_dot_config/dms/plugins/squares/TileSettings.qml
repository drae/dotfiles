// Copyright (c) 2026 Paul Owen
// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import qs.Modules.Plugins

PluginSettings {
    pluginId: "squares"

    SelectionSetting {
        settingKey: "stat"
        label: "Reading"
        defaultValue: "cpu"
        options: [
            { label: "CPU", value: "cpu" },
            { label: "RAM", value: "ram" },
            { label: "CPU temperature", value: "cpu_temp" },
            { label: "CPU power", value: "cpu_power" },
            { label: "GPU", value: "gpu" },
            { label: "GPU temperature", value: "gpu_temp" },
            { label: "GPU power", value: "gpu_power" },
            { label: "Coolant temperature", value: "coolant" },
            { label: "Pump power", value: "pump_power" }
        ]
    }
}
