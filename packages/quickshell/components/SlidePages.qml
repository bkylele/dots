pragma ComponentBehavior: Bound

import QtQuick
import qs.theme

// Keep both pages alive through a directional slide. One queued request is
// enough to honor fast navigation without replacing either visible page.
Item {
    id: root

    required property Component page
    property var initialValue
    property Item currentPage: null
    property Item outgoingPage: null
    property var pending: null
    property real progress: 1
    property int direction: 1

    clip: true

    function show(value: var, step: int): void {
        if (slide.running) {
            pending = { value, step };
            return;
        }

        const next = page.createObject(root, {
            pageValue: value,
            width: Qt.binding(() => root.width),
            height: Qt.binding(() => root.height)
        });
        if (!next)
            return;

        outgoingPage = currentPage;
        currentPage = next;
        direction = step < 0 ? -1 : 1;
        if (!outgoingPage)
            return;

        outgoingPage.enabled = false;
        progress = 0;
        outgoingPage.x = Qt.binding(() => -root.direction * root.width * root.progress);
        currentPage.x = Qt.binding(() => root.direction * root.width * (1 - root.progress));
        slide.start();
    }

    Component.onCompleted: {
        if (initialValue !== null && initialValue !== undefined)
            show(initialValue, 1);
    }

    Anim {
        id: slide

        target: root
        property: "progress"
        duration: Theme.anim.slow
        curve: Theme.anim.curves.emphasized
        from: 0
        to: 1
        onFinished: {
            root.outgoingPage?.destroy();
            root.outgoingPage = null;
            const next = root.pending;
            root.pending = null;
            if (next)
                root.show(next.value, next.step);
        }
    }
}
