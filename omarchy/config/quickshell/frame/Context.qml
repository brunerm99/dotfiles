import QtQuick

// What one screen's bar and popout agree on: which popout is showing, where it
// hangs off the bar, and whether a click has pinned it open. A pinned popout
// stays until it is dismissed or another icon is hovered.
QtObject {
    id: root

    property var window
    property string current: ""
    property string wanted: ""
    property real anchorY: 0
    property bool pinned: false
    property bool popoutHovered: false
    // A mouse button that went down inside the popout is still down.
    property bool held: false

    // A hover-opened popout outlives the pointer leaving for a moment, so it can
    // be reached across the gap between its bar icon and the popout itself.
    readonly property bool lingering: !pinned && current !== "" && wanted !== current && !popoutHovered && !held

    property Timer closer: Timer {
        interval: 260
        running: root.lingering
        onTriggered: {
            if (root.lingering)
                root.current = "";
        }
    }

    function centreOf(item) {
        return item.mapToItem(null, 0, item.height / 2).y;
    }

    // The bar reports what the pointer is over: a popout's name, or "" for none.
    // Hovering an icon always brings its popout. A pinned one gives way to it:
    // pinning keeps a popout from closing by itself, not from being replaced.
    function request(name, item) {
        wanted = name;
        if (name === "" || (pinned && name === current))
            return;
        pinned = false;
        anchorY = centreOf(item);
        current = name;
    }

    function leaveBar() {
        wanted = "";
    }

    function toggle(name, item) {
        if (pinned && current === name) {
            close();
            return;
        }
        anchorY = centreOf(item);
        current = name;
        pinned = true;
    }

    function pin() {
        if (current !== "")
            pinned = true;
    }

    // Lets go of a pin without closing: the popout is back to staying only
    // while the pointer is on it or its icon.
    function unpin() {
        pinned = false;
    }

    function close() {
        pinned = false;
        current = "";
    }
}
