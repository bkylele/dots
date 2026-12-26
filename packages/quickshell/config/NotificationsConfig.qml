import QtQuick

// Notification popups and history (panel id "notifications").
QtObject {
    property bool enabled: true

    // Where popups appear: "top-right" | "top-left" | "bottom-right" | "bottom-left".
    property string position: "top-right"
    property int popupWidth: 350

    // Default popup lifetimes when the app doesn't ask for one (ms).
    property int lowTimeout: 4000
    property int normalTimeout: 7000

    // Render <b>/<i>/<u>/<br> in bodies and show local <img> files. Other
    // markup is dropped; remote images are never fetched. Off = plain text.
    property bool bodyMarkup: true

    // Notifications kept in history.
    property int historySize: 100
}
