import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components
import qs.modules.edges
// Register shared types for the dynamically loaded panels.
import qs.modules.dashboard as DashboardModule
import qs.modules.dashboard.resources as DashboardResourcesModule
import qs.modules.notifications as NotificationsModule
import qs.modules.launcher as LauncherModule
import qs.modules.osk as OskModule

// Entry point. Modules are loaded by path, each gated by its config section's
// `enabled`, so a module that fails to load only takes itself down.
ShellRoot {
    id: root

    // Singletons are created on first use. Core ones that own IPC handlers or
    // must run from startup are touched here; each module's entry file touches
    // its own.
    readonly property list<QtObject> eagerServices: [Panels, ThemeMode, Sun, Dashboard, Niri, Battery, Exec, Debug, Session, Audio, Brightness, Media, Wallpaper, Help]
    settings.watchFiles: !Lock.locked

    // Loads a module's entry file while `active`.
    component Module: LazyLoader {
        required property string path

        source: Quickshell.shellPath(path)
    }

    // Edge pills and the panels they unfold into (dashboard, launcher, session,
    // notification history, ...). Panels load on demand.
    Edges {}

    Module {
        path: "modules/notifications/Notifications.qml"
        active: Config.notifications.enabled
    }
    Module {
        path: "modules/wallpaper/WallpaperBackground.qml"
        active: true
    }
    Module {
        path: "modules/osd/Osd.qml"
        active: Config.osd.enabled
    }
    Module {
        path: "modules/lock/LockScreen.qml"
        active: Config.lock.enabled
    }
    Module {
        path: "modules/lock/SleepLock.qml"
        active: Config.lock.enabled && Config.lock.lockBeforeSleep && !Exec.dryRun
    }
    Module {
        path: "modules/idle/IdleMonitors.qml"
        active: Config.idle.enabled
    }
    Module {
        path: "modules/polkit/PolkitDialog.qml"
        active: Config.polkit.enabled && !Exec.dryRun
    }
    Module {
        path: "modules/battery/BatteryWarnings.qml"
        active: Config.battery.enabled
    }
    // On-screen keyboard; opened by a bottom-edge swipe or `osk` IPC only.
    Module {
        path: "modules/osk/OskWindow.qml"
        active: Config.osk.enabled
    }
}
