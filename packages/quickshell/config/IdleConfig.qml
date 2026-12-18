import QtQuick

// Idle handling: stages run in order of their timeouts. Applications can
// inhibit idle (video players); so can the "caffeine" quick action.
QtObject {
    property bool enabled: true

    property list<IdleStep> steps: [
        IdleStep { timeout: 300; action: "lock" },
        IdleStep { timeout: 330; action: "dpms" },
        IdleStep { timeout: 900; action: "suspend" }
    ]
}
