import QtQuick

// Battery warnings.
QtObject {
    property bool enabled: true

    // Warn when discharging and the charge drops to these percentages.
    property list<int> warnLevels: [20, 10, 5]
}
