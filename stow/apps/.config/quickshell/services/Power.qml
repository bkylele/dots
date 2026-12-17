pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.services

// Power profile helpers over power-profiles-daemon (Quickshell's
// PowerProfiles singleton), shaped for the dashboard's quick action.
Singleton {
    id: root

    // A profile other than Balanced is selected (the quick action lights up).
    readonly property bool active: PowerProfiles.profile !== PowerProfile.Balanced
    readonly property bool performanceAvailable: PowerProfiles.hasPerformanceProfile
    readonly property string name: {
        switch (PowerProfiles.profile) {
        case PowerProfile.PowerSaver: return "Power save";
        case PowerProfile.Performance: return "Performance";
        default: return "Balanced";
        }
    }
    readonly property string icon: {
        switch (PowerProfiles.profile) {
        case PowerProfile.PowerSaver: return "leaf";
        case PowerProfile.Performance: return "speedometer";
        default: return "scale_balance";
        }
    }

    function togglePowerSave(): void {
        if (!Exec.allowed("change power profile"))
            return;
        PowerProfiles.profile = active ? PowerProfile.Balanced : PowerProfile.PowerSaver;
    }

    function togglePerformance(): void {
        if (!Exec.allowed("change power profile"))
            return;
        if (active)
            PowerProfiles.profile = PowerProfile.Balanced;
        else if (PowerProfiles.hasPerformanceProfile)
            PowerProfiles.profile = PowerProfile.Performance;
    }
}
