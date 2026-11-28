import QtQuick

// M3 icon button (standard / tonal / filled), large touch target, state layer + ripple
Rectangle {
    id: root

    property string icon: ""
    property real iconSize: 32
    property string variant: "tonal" // "standard" | "tonal" | "filled"
    property bool enabled_: true
    property bool iconFilled: true
    property bool selected: false     // for toggles (shuffle/repeat): selected = filled tonal
    signal clicked
    signal pressAndHold

    implicitWidth: Theme.touchTarget
    implicitHeight: Theme.touchTarget
    radius: area.pressed ? Theme.radiusMedium : height / 2
    color: variant === "filled" || selected ? Theme.primary
         : variant === "tonal" ? Theme.surfaceHighest : "transparent"
    opacity: enabled_ ? 1 : 0.38
    scale: area.pressed ? 0.95 : 1

    Behavior on radius { NumberAnimation { duration: Theme.durShort } }
    Behavior on scale { NumberAnimation { duration: Theme.durShort } }
    Behavior on color { ColorAnimation { duration: Theme.durMedium } }

    Icon {
        anchors.centerIn: parent
        text: root.icon
        size: root.iconSize
        filled: root.iconFilled
        color: root.variant === "filled" || root.selected ? Theme.onPrimary : Theme.text
    }

    Pressable {
        id: area
        anchors.fill: parent
        radius: root.radius
        enabled: root.enabled_
        stateColor: root.variant === "filled" || root.selected ? Theme.onPrimary : Theme.text
        onClicked: root.clicked()
        onPressAndHold: root.pressAndHold()
    }
}
