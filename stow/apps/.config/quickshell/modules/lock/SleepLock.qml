pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    id: root

    property bool preparing: false
    property bool monitorPending: false
    property bool inhibitorFailed: false

    // logind can initiate sleep independently of our session menu (e.g. lid
    // close). Hold its delay inhibitor until the compositor confirms the lock.
    Process {
        id: monitor

        running: !monitorRetry.running
        command: ["dbus-monitor", "--system",
            "type='signal',sender='org.freedesktop.login1',path='/org/freedesktop/login1',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("member=PrepareForSleep")) {
                    root.monitorPending = true;
                    return;
                }
                if (!root.monitorPending || !line.trim().startsWith("boolean "))
                    return;
                root.monitorPending = false;
                root.preparing = line.trim() === "boolean true";
                if (root.preparing)
                    Lock.lock();
            }
        }
        onExited: monitorRetry.restart()
    }

    Timer {
        id: monitorRetry
        interval: 5000
    }

    Process {
        id: inhibitor

        running: monitor.running && !root.inhibitorFailed && !(root.preparing && Lock.secure)
        stdinEnabled: true
        // The child exits when the pipe closes even if the shell is killed.
        command: ["systemd-inhibit", "--what=sleep", "--mode=delay",
            "--who=Quickshell", "--why=Wait for the screen lock", "cat"]
        onExited: code => {
            if (code > 0 && !root.preparing) {
                root.inhibitorFailed = true;
                console.warn("SleepLock: logind delay inhibitor failed", code);
            }
        }
    }
}
