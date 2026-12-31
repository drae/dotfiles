// Copyright (c) 2026 Paul Owen
// SPDX-License-Identifier: BSD-3-Clause
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// One stats.py feeds every tile: a JSON object of readings every two seconds.
Singleton {
    id: root

    readonly property int samples: 30
    property var history: ({})
    property var latest: ({})

    function push(line) {
        let reading;
        try {
            reading = JSON.parse(line);
        } catch (e) {
            return;
        }
        const next = Object.assign({}, history);
        for (const key in reading) {
            if (reading[key] !== null)
                next[key] = (next[key] ?? []).concat(reading[key]).slice(-samples);
        }
        history = next;
        latest = reading;
    }

    Process {
        id: reader
        running: true
        command: ["python3", "-u", Qt.resolvedUrl("stats.py").toString().replace("file://", "")]
        stdout: SplitParser {
            onRead: line => root.push(line)
        }
        onExited: restart.start()
    }

    Timer {
        id: restart
        interval: 10000
        onTriggered: reader.running = true
    }
}
