import QtQuick

// The session / power menu (panel id "session").
QtObject {
    property list<SessionAction> actions: [
        SessionAction { label: "Lock"; icon: "lock"; command: ["lock"] },
        SessionAction { label: "Sleep"; icon: "power_sleep"; command: ["suspend"] },
        SessionAction { label: "Restart"; icon: "restart"; command: ["reboot"] },
        SessionAction { label: "Shut down"; icon: "power"; command: ["poweroff"] }
    ]
}
