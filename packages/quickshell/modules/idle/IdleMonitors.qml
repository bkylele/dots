pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

Variants {
    model: Config.idle.steps

    Scope {
        id: stage

        required property IdleStep modelData
        property bool ranIdleAction: false

        function runIdle(): void {
            switch (modelData.action) {
            case "lock":
                Lock.lock();
                break;
            case "dpms":
                if (Niri.available && (!Exec.dryRun || Exec.nested)) {
                    Niri.action("PowerOffMonitors");
                    ranIdleAction = true;
                }
                break;
            case "suspend":
                Session.suspend();
                break;
            case "command":
                if (modelData.command.length)
                    ranIdleAction = Exec.system(modelData.command);
                break;
            default:
                console.warn("Idle: unknown action", modelData.action);
            }
        }

        function resume(): void {
            if (!ranIdleAction)
                return;
            ranIdleAction = false;
            if (modelData.action === "dpms")
                Niri.action("PowerOnMonitors");
            else if (modelData.resumeCommand.length)
                Exec.system(modelData.resumeCommand);
        }

        IdleMonitor {
            enabled: !Idle.inhibited && stage.modelData.timeout > 0
            timeout: stage.modelData.timeout
            respectInhibitors: true
            onIsIdleChanged: {
                if (isIdle && enabled)
                    stage.runIdle();
                else
                    stage.resume();
            }
            onEnabledChanged: {
                if (!enabled)
                    stage.resume();
            }
        }
    }
}
