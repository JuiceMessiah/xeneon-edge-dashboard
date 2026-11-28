import QtQuick
import QtQuick.Effects

// M3 touch feedback for any tappable surface: 12% state layer while pressed + a ripple
// from the touch point, clipped to the surface's rounded shape.
// Put it inside the surface with anchors.fill: parent and set radius to match.
MouseArea {
    id: root

    property real radius: 0
    property color stateColor: Theme.text
    readonly property bool animating: rippleAnim.running

    pressAndHoldInterval: 550

    Item {
        id: fx
        anchors.fill: parent
        visible: root.pressed || root.animating
        layer.enabled: visible
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: maskShape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Rectangle {
            anchors.fill: parent
            color: root.stateColor
            opacity: root.pressed ? 0.12 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durShort } }
        }

        Rectangle {
            id: ripple
            property real cx: 0
            property real cy: 0
            readonly property real maxR: Math.sqrt(root.width * root.width + root.height * root.height)
            width: 0
            height: width
            radius: width / 2
            x: cx - width / 2
            y: cy - height / 2
            color: root.stateColor
            opacity: 0
        }
    }

    Rectangle {
        id: maskShape
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }

    ParallelAnimation {
        id: rippleAnim
        NumberAnimation { target: ripple; property: "width"; from: 0; to: ripple.maxR * 2; duration: 450; easing.type: Easing.OutCubic }
        NumberAnimation { target: ripple; property: "opacity"; from: 0.16; to: 0; duration: 550; easing.type: Easing.InQuad }
    }

    onPressed: mouse => { ripple.cx = mouse.x; ripple.cy = mouse.y; }
    onReleased: rippleAnim.restart()
}
