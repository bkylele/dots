import QtQuick
import Quickshell

// The configuration schema: every section and its defaults. Don't edit this to
// configure the shell; override values in Config.qml instead. Each section's
// file documents its options.
Singleton {
    property AppearanceConfig appearance: AppearanceConfig {}
    property GeneralConfig general: GeneralConfig {}
    property EdgesConfig edges: EdgesConfig {}
    property DashboardConfig dashboard: DashboardConfig {}
    property LauncherConfig launcher: LauncherConfig {}
    property OsdConfig osd: OsdConfig {}
    property NotificationsConfig notifications: NotificationsConfig {}
    property SessionConfig session: SessionConfig {}
    property LockConfig lock: LockConfig {}
    property IdleConfig idle: IdleConfig {}
    property PolkitConfig polkit: PolkitConfig {}
    property BatteryConfig battery: BatteryConfig {}
    property OskConfig osk: OskConfig {}
}
