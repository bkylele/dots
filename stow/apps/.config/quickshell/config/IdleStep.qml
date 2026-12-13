import QtQuick

// One idle stage: after `timeout` seconds without input, run `action`.
QtObject {
    property int timeout: 300
    // "lock" | "dpms" (screens off) | "suspend" | "command"
    property string action: "lock"
    // For action "command": an argv list run when idle, and optionally when
    // input resumes.
    property list<string> command: []
    property list<string> resumeCommand: []
}
