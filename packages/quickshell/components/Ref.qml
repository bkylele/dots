import QtQuick

// Holds a reference on a service that does work only while someone needs it
// (`refs > 0`), for as long as `active` is true and this object exists. When
// the view is destroyed (a closed panel), the reference goes with it:
//
//   Ref { service: Battery; active: root.visible }
//
// `counter` names the service property to count, for services that offer more
// than one level of interest (e.g. Tailscale's "detailRefs" polls faster).
QtObject {
    id: root

    required property QtObject service
    property bool active: true
    property string counter: "refs"

    property QtObject held: null

    function sync(): void {
        const want = active ? service : null;
        if (want === held)
            return;
        if (held)
            held[counter]--;
        held = want;
        if (held)
            held[counter]++;
    }

    onActiveChanged: sync()
    onServiceChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: {
        if (held)
            held[counter]--;
        held = null;
    }
}
