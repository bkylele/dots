pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Current weather from wttr.in. Views hold a reference (`Ref { service: Weather }`);
// the network is touched only while refs > 0, and a reopened dashboard reuses
// the last result unless it is older than the refresh interval.
Singleton {
    id: root

    // Views that are showing the weather: refs++ / refs-- (use Ref).
    property int refs: 0

    property string temperature: "--°"
    property string condition: "Weather"
    property string icon: "weather_sunny"
    // Milliseconds since the epoch of the last successful fetch; 0 = never.
    property real lastUpdated: 0

    property string fetchedLocation: ""
    readonly property string location: fetchedLocation || Config.dashboard.weatherLocation || "Local forecast"

    readonly property int intervalMs: Math.max(60, Config.dashboard.weatherInterval) * 1000

    // Set when the settings change during a fetch, whose result is then stale.
    property bool refetch: false

    function conditionIcon(value: string): string {
        const text = value.toLowerCase();
        if (text.includes("thunder") || text.includes("storm")) return "weather_lightning";
        if (text.includes("snow") || text.includes("blizzard") || text.includes("sleet")) return "weather_snowy";
        if (text.includes("rain") || text.includes("drizzle") || text.includes("shower")) return "weather_rainy";
        if (text.includes("fog") || text.includes("mist") || text.includes("haze")) return "weather_fog";
        if (text.includes("partly")) return "weather_partly_cloudy";
        if (text.includes("cloud") || text.includes("overcast")) return "weather_cloudy";
        return "weather_sunny";
    }

    function refresh(): void {
        if (Exec.dryRun)
            return;
        if (weatherProcess.running)
            return;
        const unit = Config.dashboard.weatherFahrenheit ? "u" : "m";
        const locationPath = Config.dashboard.weatherLocation
                ? encodeURIComponent(Config.dashboard.weatherLocation.trim()) : "";
        weatherProcess.command = ["curl", "-fsS", "--max-time", "5",
                                  `https://wttr.in/${locationPath}?${unit}&format=%t|%C|%l`];
        weatherProcess.running = true;
    }

    onRefsChanged: {
        if (refs === 1 && (lastUpdated === 0 || Date.now() - lastUpdated > intervalMs))
            refresh();
    }

    // The data no longer matches the settings: forget its age so the next
    // opportunity refetches (now, if someone is looking).
    function settingsChanged(): void {
        lastUpdated = 0;
        fetchedLocation = "";
        if (weatherProcess.running)
            refetch = true;
        else if (refs > 0)
            refresh();
    }

    Connections {
        target: Config.dashboard

        function onWeatherLocationChanged(): void {
            root.settingsChanged();
        }

        function onWeatherFahrenheitChanged(): void {
            root.settingsChanged();
        }
    }

    Timer {
        interval: root.intervalMs
        running: root.refs > 0
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: weatherProcess

        stdout: StdioCollector {
            onStreamFinished: {
                if (root.refetch)
                    return;
                const parts = text.trim().split("|");
                if (parts.length < 3)
                    return;
                root.temperature = parts[0].replace("+", "").trim();
                root.condition = parts[1].trim();
                root.fetchedLocation = parts[2].split(",")[0].trim();
                root.icon = root.conditionIcon(parts[1]);
                root.lastUpdated = Date.now();
            }
        }
        onExited: {
            if (!root.refetch)
                return;
            root.refetch = false;
            if (root.refs > 0)
                root.refresh();
        }
    }
}
