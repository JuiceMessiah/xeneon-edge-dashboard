import QtQuick

// M3 switch, scaled up for touch
Rectangle {
    id: root

    property bool checked: false
    signal toggled

    implicitWidth: 104
    implicitHeight: 60
    radius: height / 2
    color: checked ? Theme.primary : Theme.surfaceHighest
    border.width: checked ? 0 : 3
    border.color: Theme.overlay0

    Behavior on color { ColorAnimation { duration: Theme.durMedium } }

    Rectangle {
        id: thumb
        property real size: root.checked ? root.height - 14 : (area.pressed ? root.height - 14 : root.height - 26)
        width: size
        height: size
        radius: size / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - 7 : (root.height - size) / 2
        color: root.checked ? Qt.darker(Theme.primary, 2.6) : Theme.overlay1

        Behavior on x { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        Behavior on size { NumberAnimation { duration: Theme.durShort } }

        Icon {
            anchors.centerIn: parent
            text: root.checked ? "check" : "close"
            size: 24
            color: root.checked ? Theme.primary : Theme.surfaceHighest
            visible: root.checked
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -10
        onClicked: root.toggled()
    }
}
