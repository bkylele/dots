pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Today's sunrise and sunset where the user is, for the light/dark schedule.
// The times come from a local solar calculation (NOAA's sunrise equation), so
// only the location needs the network: appearance.latitude/longitude, or a
// rough IP lookup (ipinfo.io) cached for a week.
//
//   Sun.known     a location is available
//   Sun.isDay     the sun is up now (re-evaluated every minute)
//   Sun.sunrise / Sun.sunset   today's times (Date), or null in polar day/night
Singleton {
    id: root

    readonly property real latitude: isFinite(Config.appearance.latitude) ? Config.appearance.latitude : saved.latitude
    readonly property real longitude: isFinite(Config.appearance.longitude) ? Config.appearance.longitude : saved.longitude
    readonly property bool known: isFinite(latitude) && isFinite(longitude)

    // Bumped every minute and on resume, so the bindings below re-evaluate.
    property double now: Date.now()
    readonly property var times: known ? sunTimes(new Date(now), latitude, longitude) : null
    readonly property var sunrise: times?.sunrise ?? null
    readonly property var sunset: times?.sunset ?? null
    readonly property bool isDay: {
        if (!times)
            return true;
        if (times.polar !== "")
            return times.polar === "day";
        const rise = times.sunrise.getTime(), set = times.sunset.getTime();
        // Far from the timezone's meridian the sun can set before it rises
        // within one local day; then day is the part outside [set, rise).
        return rise < set ? now >= rise && now < set : now >= rise || now < set;
    }

    readonly property bool wanted: Config.appearance.followSun
        && !(isFinite(Config.appearance.latitude) && isFinite(Config.appearance.longitude))

    // NOAA sunrise equation (zenith 90.833°: the upper limb at the horizon,
    // with refraction). Accurate to about a minute away from the poles.
    function sunTimes(day: date, lat: real, lon: real): var {
        const rad = Math.PI / 180;
        const y = day.getFullYear(), m = day.getMonth(), d = day.getDate();
        const dayOfYear = Math.round((Date.UTC(y, m, d) - Date.UTC(y, 0, 0)) / 864e5);
        const lngHour = lon / 15;
        const localNoon = new Date(y, m, d, 12).getTime();

        function event(rising) {
            const t = dayOfYear + ((rising ? 6 : 18) - lngHour) / 24;
            const M = 0.9856 * t - 3.289;
            const L = ((M + 1.916 * Math.sin(M * rad) + 0.020 * Math.sin(2 * M * rad) + 282.634) % 360 + 360) % 360;
            let RA = ((Math.atan(0.91764 * Math.tan(L * rad)) / rad) % 360 + 360) % 360;
            RA = (RA + Math.floor(L / 90) * 90 - Math.floor(RA / 90) * 90) / 15;
            const sinDec = 0.39782 * Math.sin(L * rad);
            const cosDec = Math.cos(Math.asin(sinDec));
            const cosH = (Math.cos(90.833 * rad) - sinDec * Math.sin(lat * rad)) / (cosDec * Math.cos(lat * rad));
            if (cosH > 1)
                return "night";
            if (cosH < -1)
                return "day";
            const H = (rising ? 360 - Math.acos(cosH) / rad : Math.acos(cosH) / rad) / 15;
            const T = H + RA - 0.06571 * t - 6.622;
            const UT = ((T - lngHour) % 24 + 24) % 24;
            // The UTC date of the event can differ from the local one: take the
            // instant nearest this local day's noon.
            let at = Date.UTC(y, m, d) + UT * 3600e3;
            while (at - localNoon > 12 * 3600e3)
                at -= 864e5;
            while (localNoon - at > 12 * 3600e3)
                at += 864e5;
            return new Date(at);
        }

        const rise = event(true), set = event(false);
        if (typeof rise === "string" || typeof set === "string")
            return { polar: typeof rise === "string" ? rise : set, sunrise: null, sunset: null };
        return { polar: "", sunrise: rise, sunset: set };
    }

    Timer {
        interval: 60 * 1000
        running: Config.appearance.followSun
        repeat: true
        triggeredOnStart: true
        // Wall-clock jumps (suspend) are caught on the next tick.
        onTriggered: root.now = Date.now()
    }

    // --- Location from the IP address, only when it isn't configured ---
    function locate(): void {
        if (!wanted || Exec.dryRun || lookup.running)
            return;
        if (isFinite(saved.latitude) && Date.now() - saved.updated < 7 * 864e5)
            return;
        lookup.running = true;
    }

    onWantedChanged: locate()
    Component.onCompleted: locate()

    Timer {
        // Retry hourly until a lookup succeeds (offline at login, ...).
        interval: 3600 * 1000
        running: root.wanted && !isFinite(saved.latitude)
        repeat: true
        onTriggered: root.locate()
    }

    Process {
        id: lookup

        command: ["curl", "-fsS", "--max-time", "5", "https://ipinfo.io/loc"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",").map(Number);
                if (parts.length !== 2 || !parts.every(isFinite))
                    return;
                saved.latitude = parts[0];
                saved.longitude = parts[1];
                saved.updated = Date.now();
            }
        }
    }

    StateFile {
        name: "location"
        adapter: JsonAdapter {
            id: saved

            property real latitude: NaN
            property real longitude: NaN
            property double updated: 0
        }
    }
}
