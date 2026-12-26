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
        // A newer popup from the same app replaces the visible ones and
        // carries their count ("+N"), so a burst never fills the screen.
        if (entry.popup && entry.appName) {
            for (const old of entries) {
                if (old.popup && !old.dismissing && !old.interacting && old.appName === entry.appName) {
                    entry.stacked += old.stacked + 1;
                    dismissPopup(old);
                }
            }
        }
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

    // Hide every on-screen popup (with its exit animation); history is kept.
    function dismissAll(): void {
        for (const entry of Array.from(popups))
            dismissPopup(entry);
    }

    // Clear one app's notifications from history, animated.
    function removeGroup(appName: string): void {
        for (const entry of Array.from(history)) {
            if (entry.appName === appName)
                removeAnimated(entry);
        }
    }

    // Body markup is untrusted. Only <b>, <i>, <u> and <br> survive (as bare
    // tags, balanced); every other tag is dropped, text is entity-escaped, and
    // the first <img> pointing at a local file becomes `image` (never fetched
    // from the network).
    function parseBody(body: string): var {
        const out = {
            text: "",
            image: ""
        };
        const open = {
            b: 0,
            i: 0,
            u: 0
        };
        const text = String(body);
        const re = /<\s*(\/?)\s*([a-zA-Z0-9]+)([^>]*)>/g;
        const esc = s => s.replace(/&(?!(amp|lt|gt|quot|apos|nbsp|#[0-9]+);)/g, "&amp;").replace(/</g, "&lt;");
        let last = 0;
        let m;
        while ((m = re.exec(text)) !== null) {
            out.text += esc(text.slice(last, m.index));
            last = re.lastIndex;
            const tag = m[2].toLowerCase();
            if (tag === "br") {
                out.text += "<br>";
            } else if (tag in open) {
                if (m[1] === "/") {
                    if (open[tag] > 0) {
                        open[tag]--;
                        out.text += "</" + tag + ">";
                    }
                } else {
                    open[tag]++;
                    out.text += "<" + tag + ">";
                }
            } else if (tag === "img" && !out.image) {
                const src = /src\s*=\s*["']([^"']+)["']/i.exec(m[3]);
                const path = src ? src[1] : "";
                if (path.startsWith("file:///"))
                    out.image = path;
                else if (path.startsWith("/") && !path.startsWith("//"))
                    out.image = "file://" + path;
            }
        }
        out.text += esc(text.slice(last));
        for (const tag of ["b", "i", "u"]) {
            for (; open[tag] > 0; open[tag]--)
                out.text += "</" + tag + ">";
        }
        return out;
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
                bodyMarkupSupported: Config.notifications.bodyMarkup
                bodyImagesSupported: Config.notifications.bodyMarkup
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
        // Older popups from the same app folded into this one.
        property int stacked: 0
        readonly property var parsedBody: Config.notifications.bodyMarkup ? root.parseBody(body) : ({
                text: body,
                image: ""
            })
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
        // urgency: "low" | "normal" | "critical"
        function sendUrgent(summary: string, body: string, urgency: string): void { root.send(summary, body, urgency, ""); }
        function dismissAll(): void { root.dismissAll(); }
    }
}
