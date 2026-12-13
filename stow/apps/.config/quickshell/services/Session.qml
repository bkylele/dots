pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property bool suspendPending: false

    function lock(): void {
        Lock.lock();
    }

    function suspend(): void {
        if (Exec.dryRun || !Config.lock.enabled || !Config.lock.lockBeforeSleep || Lock.secure) {
            Exec.system(["systemctl", "suspend"]);
        } else if (Lock.lock()) {
            suspendPending = true;
            lockTimeout.restart();
        }
    }

    function logout(): void {
        if (Exec.dryRun)
            Exec.system(["niri", "msg", "action", "quit", "--skip-confirmation"]);
        else
            Niri.action("Quit", { skip_confirmation: true });
    }

    function reboot(): void {
        Exec.system(["systemctl", "reboot"]);
    }

    function poweroff(): void {
        Exec.system(["systemctl", "poweroff"]);
    }

    function run(command: var): void {
        if (!command.length)
            return;
        if (command.length === 1) {
            switch (command[0]) {
            case "lock": lock(); return;
            case "suspend": suspend(); return;
            case "logout": logout(); return;
            case "reboot": reboot(); return;
            case "poweroff": poweroff(); return;
            }
        }
        Exec.system(command);
    }

    Connections {
        target: Lock
        function onSecureChanged(): void {
            if (!root.suspendPending || !Lock.secure)
                return;
            lockTimeout.stop();
            root.suspendPending = false;
            Exec.system(["systemctl", "suspend"]);
        }
    }

    Timer {
        id: lockTimeout
        interval: 4000
        onTriggered: {
            root.suspendPending = false;
            Notifs.send(qsTr("Suspend canceled"), qsTr("The compositor did not confirm the session lock."), "critical", "");
        }
    }

    IpcHandler {
        target: "session"
        function lock(): void { root.lock(); }
        function suspend(): void { root.suspend(); }
        function logout(): void { root.logout(); }
        function reboot(): void { root.reboot(); }
        function poweroff(): void { root.poweroff(); }
    }
}
