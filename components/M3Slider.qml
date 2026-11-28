import QtQuick

// M3 Expressive slider: tall rounded track, filled active part, bar handle, leading icon.
// - Drag or tap anywhere on the track: jumps to that position (value 0..1).
// - Tap the leading icon (without dragging): iconClicked() (e.g. toggle light / mute).
// - off: shows an empty track and an outlined icon, regardless of value.
Item {
    id: root

    property real value: 0
    property bool off: false
    property color accent: Theme.primary
    property color onAccent: Theme.onPrimary
    property string icon: ""
    property string offIcon: icon
    property bool invertIcon: false   // icon = inverse of the colour underneath it
    readonly property bool dragging: area.dragging
    signal moved(real v)
    signal released(real v)
    signal iconClicked

    implicitHeight: Theme.touchTarget

    readonly property real handleGap: 6
    readonly property real handleW: 6
    readonly property real iconZone: 72
    // while dragging, show the finger position without overwriting the bound value
    property real dragValue: 0
    readonly property real shown: off && !area.dragging ? 0 : Math.max(0, Math.min(1, area.dragging ? dragValue : value))
    readonly property real px: shown * (width - handleW)
    readonly property bool filledUnderIcon: shown > 0.001 && px - handleGap > iconZone - 8

    // active (filled) part
    Rectangle {
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        width: Math.max(height * 0.5, root.px - root.handleGap)
        radius: Theme.radiusMedium
        color: root.accent
        visible: root.shown > 0.001
        Behavior on color { ColorAnimation { duration: Theme.durMedium } }
    }

    // inactive track
    Rectangle {
        x: root.shown > 0.001 ? root.px + root.handleW + root.handleGap : 0
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        width: Math.max(0, root.width - x)
        radius: Theme.radiusMedium
        color: Theme.surfaceHighest
    }

    // handle
    Rectangle {
        x: root.px
        anchors.verticalCenter: parent.verticalCenter
        width: root.handleW
        height: parent.height + 12
        radius: 3
        color: root.accent
        visible: root.shown > 0.001
    }

    // leading icon (tap target)
    Rectangle {
        id: iconBg
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: root.iconZone - 12
        height: parent.height - 12
        radius: Theme.radiusSmall
        color: area.iconPressed ? Qt.alpha(root.filledUnderIcon ? root.onAccent : Theme.text, 0.14) : "transparent"
        Icon {
            anchors.centerIn: parent
            text: root.off ? root.offIcon : root.icon
            size: 30
            filled: !root.off
            color: root.invertIcon ? Theme.inverse(root.filledUnderIcon ? root.accent : Theme.surfaceHighest)
                 : root.filledUnderIcon ? root.onAccent : root.off ? Theme.subtext0 : Theme.text
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.topMargin: -8
        anchors.bottomMargin: -8
        preventStealing: true

        property bool iconPressed: false
        property bool dragging: false
        property real startX: 0

        function valueAt(x) {
            return Math.max(0, Math.min(1, (x - root.handleW / 2) / (root.width - root.handleW)));
        }
        onPressed: mouse => {
            startX = mouse.x;
            if (mouse.x < root.iconZone && root.icon !== "") {
                iconPressed = true; // decide on release (tap) or movement (drag)
            } else {
                dragging = true;
                root.dragValue = valueAt(mouse.x);
                root.moved(root.dragValue);
            }
        }
        onPositionChanged: mouse => {
            if (iconPressed && Math.abs(mouse.x - startX) > 12) {
                iconPressed = false;
                dragging = true;
            }
            if (dragging) {
                root.dragValue = valueAt(mouse.x);
                root.moved(root.dragValue);
            }
        }
        onReleased: {
            if (iconPressed) {
                iconPressed = false;
                root.iconClicked();
            } else if (dragging) {
                dragging = false;
                root.released(root.dragValue);
            }
        }
        onCanceled: { iconPressed = false; dragging = false; }
    }
}
