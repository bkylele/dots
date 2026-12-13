import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.config
import qs.theme
import qs.components
import qs.services

Item {
    id: root

    property string temperature: "--°"
    property string condition: "Weather"
    property string location: Config.dashboard.weatherLocation || "Local forecast"
    property string icon: "weather_sunny"
    property bool compact: false

    implicitWidth: 220
    implicitHeight: 58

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

    Process {
        id: weatherProcess
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("|");
                if (parts.length < 3)
                    return;
                root.temperature = parts[0].replace("+", "").trim();
                root.condition = parts[1].trim();
                root.location = parts[2].split(",")[0].trim();
                root.icon = root.conditionIcon(parts[1]);
            }
        }
    }

    Timer {
        interval: Math.max(60, Config.dashboard.weatherInterval) * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
    Component.onCompleted: refresh()

    RowLayout {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width)
        spacing: root.compact ? Theme.spacing.xs : Theme.spacing.md

        Icon {
            name: root.icon
            size: root.compact ? Theme.font.lg : Theme.font.xl
            color: Theme.color.accent
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: root.compact ? `${root.temperature}  ${root.condition}` : root.temperature
                font.pixelSize: root.compact ? Theme.font.sm + 1 : Theme.font.lg + 1
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                visible: !root.compact
                text: root.condition
                color: Theme.color.textMuted
                font.pixelSize: Theme.font.xs + 1
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: root.location
                color: Theme.color.textDim
                font.pixelSize: Theme.font.xs + 1
                elide: Text.ElideRight
            }
        }
    }
}
