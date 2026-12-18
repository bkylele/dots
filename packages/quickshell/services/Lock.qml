pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.config

Singleton {
    id: root

    property bool locked: false
    property bool secure: false
    property string prompt: qsTr("Password")
    property string message: ""
    property bool responseVisible: false
    readonly property bool waiting: pam.active && !pam.responseRequired

    // Kept only until PAM issues its first prompt; never persisted or logged.
    property string pendingResponse: ""

    function lock(): bool {
        if (!Config.lock.enabled)
            return false;
        if (Exec.dryRun && !Exec.nested) {
            console.log("Lock: dry run");
            return false;
        }
        if (!locked) {
            prompt = qsTr("Password");
            message = "";
            responseVisible = false;
            Panels.close();
            locked = true;
        }
        return true;
    }

    function submit(response: string): void {
        if (!secure || waiting || response === "")
            return;
        message = "";
        if (pam.active) {
            pam.respond(response);
        } else {
            pendingResponse = response;
            pam.start();
        }
    }

    PamContext {
        id: pam

        config: Config.lock.pamService || "password.conf"
        configDirectory: Config.lock.pamService ? "/etc/pam.d" : Quickshell.shellPath("assets/pam")

        onPamMessage: {
            if (!responseRequired) {
                root.message = message;
                return;
            }
            if (root.pendingResponse !== "") {
                const response = root.pendingResponse;
                root.pendingResponse = "";
                respond(response);
                return;
            }
            root.prompt = message.trim() || qsTr("Password");
            root.responseVisible = responseVisible;
        }

        onCompleted: result => {
            root.pendingResponse = "";
            root.prompt = qsTr("Password");
            root.responseVisible = false;
            if (result === PamResult.Success) {
                root.message = "";
                root.locked = false;
            } else {
                root.message = qsTr("Authentication failed");
            }
        }

        onError: {
            root.pendingResponse = "";
            root.message = qsTr("Authentication service unavailable");
        }
    }

    IpcHandler {
        enabled: Config.lock.enabled
        target: "lock"
        function lock(): bool { return root.lock(); }
        function status(): string {
            return root.secure ? "locked" : root.locked ? "requesting lock" : "unlocked";
        }
    }
}
