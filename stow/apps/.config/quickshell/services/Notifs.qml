pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.components
import qs.config
import qs.theme

Singleton {
    id: root

    readonly property bool dnd: saved.dnd
    readonly property var history: entries.filter(entry => !entry.isTransient)
    readonly property var popups: entries.filter(entry => entry.popup)
    property list<Notice> entries: []

    function setDnd(enabled: bool): void {
        saved.dnd = enabled;
        if (enabled) {
            for (const entry of entries) {
                if (entry.urgency !== NotificationUrgency.Critical)
                    entry.popup = false;
            }
        }
    }

    function toggleDnd(): void {
        setDnd(!dnd);
    }

    function insert(fields: var): void {
        const entry = notice.createObject(root, fields);
        if (!entry)
            return;
        entries = [entry, ...entries];
        const archived = history.slice(Math.max(0, Config.notifications.historySize));
        for (const old of archived) {
            if (!old.popup)
                remove(old);
        }
        if (!entry.isTransient)
            saveTimer.restart();
    }

    // Shell notices use the same display and history policy as D-Bus notices.
    function send(summary: string, body: string, urgency: string, icon: string): void {
        if (!Config.notifications.enabled)
            return;
        const level = urgency === "critical" ? NotificationUrgency.Critical
            : urgency === "low" ? NotificationUrgency.Low : NotificationUrgency.Normal;
        insert({
            summary,
            body,
            urgency: level,
            appIcon: icon,
            appName: "Quickshell",
            popup: !dnd || level === NotificationUrgency.Critical
        });
    }

    function remove(entry: Notice): void {
        if (!entries.includes(entry))
            return;
        entries = entries.filter(candidate => candidate !== entry);
        entry.notification?.dismiss();
        if (!entry.isTransient)
            saveTimer.restart();
        entry.destroy();
    }

    // Hide a popup now, then retain transient/overflow entries until their
    // slide-out has finished so the animated delegate keeps its contents.
    function dismissPopup(entry: Notice): void {
        if (!entries.includes(entry) || !entry.popup)
            return;
        entry.dismissing = true;
        if (entry.isTransient || history.indexOf(entry) >= Config.notifications.historySize) {
            entry.deferRemoval = true;
        }
        entry.deferCleanup();
        entry.notification?.dismiss();
        if (entry.deferRemoval && !entry.notification)
            entry.deferCleanup();
    }

    // Remove a history card after its ListView delegate has slid away.
    function removeAnimated(entry: Notice): void {
        if (!entries.includes(entry))
            return;
        entry.deferRemoval = true;
        entry.removeAfterAnimation = true;
        entries = entries.filter(candidate => candidate !== entry);
        entry.notification?.dismiss();
        if (!entry.isTransient)
            saveTimer.restart();
        entry.deferCleanup();
    }

    function clear(): void {
        for (const entry of Array.from(entries))
            remove(entry);
    }

    StateFile {
        name: "notifications"
        adapter: JsonAdapter {
            id: saved

            property bool dnd: false
            property var history: []
        }
        onLoaded: {
            const stored = Array.isArray(saved.history) ? saved.history : [];
            const existing = root.entries.filter(entry => !!entry.notification || entry.popup);
            const capacity = Math.max(0, Config.notifications.historySize - existing.length);
            root.entries = existing.concat(stored.slice(0, capacity)
                .filter(entry => entry && typeof entry.summary === "string")
                .map(entry => notice.createObject(root, {
                    summary: entry.summary,
                    body: String(entry.body ?? ""),
                    appName: String(entry.appName ?? ""),
                    appIcon: String(entry.appIcon ?? ""),
                    time: Number(entry.time) || 0
                })));
        }
    }

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: {
            saved.history = root.history.slice(0, Math.max(0, Config.notifications.historySize)).map(entry => ({
                summary: entry.summary,
                body: entry.body,
                appName: entry.appName,
                appIcon: entry.appIcon,
                time: entry.time
            }));
        }
    }

    Loader {
        active: Config.notifications.enabled
        sourceComponent: Component {
            NotificationServer {
                // History is restored separately as plain data. Replaying live
                // notices would duplicate the restored entries after reload.
                keepOnReload: false
                persistenceSupported: true
                bodySupported: true
                actionsSupported: true
                imageSupported: true
                inlineReplySupported: true

                onNotification: notification => {
                    if (notification.transient && root.dnd && notification.urgency !== NotificationUrgency.Critical)
                        return;
                    notification.tracked = true;
                    root.insert({
                        notification,
                        popup: !root.dnd || notification.urgency === NotificationUrgency.Critical
                    });
                }
            }
        }
    }

    component Notice: Scope {
        id: entry

        property Notification notification: null
        property string summary: ""
        property string body: ""
        property string appName: ""
        property string appIcon: ""
        property int urgency: NotificationUrgency.Normal
        property bool isTransient: false
        property double time: Date.now()
        property bool popup: false
        property bool dismissing: false
        property bool interacting: false
        property bool expired: false
        property bool deferRemoval: false
        property bool removeAfterAnimation: false

        function sync(): void {
            if (!notification)
                return;
            summary = notification.summary;
            body = notification.body;
            appName = notification.appName;
            appIcon = notification.appIcon;
            urgency = notification.urgency;
            isTransient = notification.transient;
            if (expires.eligible)
                expires.restart();
            if (!isTransient)
                saveTimer.restart();
        }

        function deferCleanup(): void {
            dismissCleanup.restart();
        }

        function expire(): void {
            expired = true;
            popup = false;
            if (notification?.resident)
                return;
            notification?.expire();
            if (!notification && (isTransient || root.history.indexOf(entry) >= Config.notifications.historySize))
                root.remove(entry);
        }

        Component.onCompleted: sync()

        Connections {
            target: entry.notification
            function onSummaryChanged(): void { entry.sync(); }
            function onBodyChanged(): void { entry.sync(); }
            function onExpireTimeoutChanged(): void { entry.sync(); }
            function onClosed(): void {
                if (!entry.dismissing)
                    entry.popup = false;
                entry.notification = null;
                if (entry.isTransient || root.history.indexOf(entry) >= Config.notifications.historySize) {
                    if (entry.deferRemoval)
                        entry.deferCleanup();
                    else
                        root.remove(entry);
                }
            }
        }

        Timer {
            id: dismissCleanup

            interval: Math.max(1, Theme.anim.normal + 50)
            onTriggered: {
                entry.popup = false;
                entry.dismissing = false;
                entry.deferRemoval = false;
                if (entry.removeAfterAnimation) {
                    entry.removeAfterAnimation = false;
                    entry.destroy();
                    return;
                }
                if (!entry.popup && !entry.notification
                        && (entry.isTransient || root.history.indexOf(entry) >= Config.notifications.historySize))
                    root.remove(entry);
            }
        }

        Timer {
            id: expires

            readonly property real requested: entry.notification?.expireTimeout ?? -1

            interval: Math.max(1, requested > 0 ? requested
                : entry.urgency === NotificationUrgency.Low ? Config.notifications.lowTimeout
                : Config.notifications.normalTimeout)
            readonly property bool eligible: !entry.expired && (entry.popup || entry.notification !== null)
                && !entry.interacting && requested !== 0
                && (requested > 0 || entry.urgency !== NotificationUrgency.Critical)
            running: eligible
            onTriggered: entry.expire()
        }
    }

    Component {
        id: notice
        Notice {}
    }

    IpcHandler {
        enabled: Config.notifications.enabled
        target: "notifications"

        function dnd(): bool { return root.dnd; }
        function toggleDnd(): bool {
            root.toggleDnd();
            return root.dnd;
        }
        function setDnd(enabled: bool): void { root.setDnd(enabled); }
        function clear(): void { root.clear(); }
        function send(summary: string, body: string): void { root.send(summary, body, "normal", ""); }
    }
}
