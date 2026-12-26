import QtQuick

// The circular dashboard (panel id "dashboard").
QtObject {
    // Diameter of the circular dashboard, in pixels.
    property int size: 650

    // Tabs, in order. id "foo-bar" loads modules/dashboard/tabs/FooBar.qml.
    property list<var> tabs: ["overview", "player", "resources"]

    // Quick-action toggles on the overview tab, in order. Left-click toggles,
    // right-click, press and hold, or press Menu for the action's detail panel.
    // id "foo-bar" loads modules/dashboard/quickactions/FooBar.qml.
    property list<var> quickActions: ["wifi", "bluetooth", "power-profile", "dnd", "caffeine", "dark-mode"]

    // Weather (wttr.in). Empty location: guessed from your IP address.
    property string weatherLocation: ""
    property bool weatherFahrenheit: true
    property int weatherInterval: 600   // seconds between refreshes

    // Polling is scoped to the visible overview tab. Weather uses wttr.in;
    // an empty location lets the service infer it from the public IP.
    property int statsInterval: 2       // seconds between system-stat samples
}
