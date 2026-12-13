import QtQuick

// On-screen display for volume / brightness / media changes.
QtObject {
    property bool enabled: true

    // How long the OSD stays up after the last change (ms).
    property int timeout: 1500

    // Step for the volume/brightness IPC commands, in percent.
    property int volumeStep: 5
    property int brightnessStep: 10
}
