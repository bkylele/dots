pragma Singleton

import QtQuick
import Quickshell
import qs.config

// The one clock everything binds to, ticking each second.
//   Time.date            a JS Date
//   Time.format("ddd d") Qt date/time format string
Singleton {
    id: root

    readonly property date date: clock.date
    readonly property int hours: clock.hours
    readonly property int minutes: clock.minutes
    readonly property int seconds: clock.seconds

    // "h:mm ap" or "HH:mm" per general.clock24h.
    readonly property string timeFormat: Config.general.clock24h ? "HH:mm" : "h:mm ap"

    function format(fmt: string): string {
        return Qt.formatDateTime(clock.date, fmt);
    }

    SystemClock {
        id: clock

        precision: SystemClock.Seconds
    }
}
