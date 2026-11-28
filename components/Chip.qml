import QtQuick

// M3 filter/selection chip, touch-sized. Selected = Mauve filled (the one selection style).
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property bool selected: false
    signal clicked

    implicitHeight: Theme.touchTarget
    implicitWidth: row.implicitWidth + 40
    radius: selected ? Theme.radiusMedium : height / 2
    color: selected ? Theme.primary : Theme.surfaceHigh
    Behavior on radius { NumberAnimation { duration: Theme.durShort } }
    Behavior on color { ColorAnimation { duration: Theme.durMedium } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon {
            visible: root.icon !== "" || root.selected
            text: root.selected ? "check" : root.icon
            size: 24
            color: root.selected ? Theme.onPrimary : Theme.subtext1
            anchors.verticalCenter: parent.verticalCenter
        }
        Txt {
            text: root.label
            size: 20
            font.weight: Font.Medium
            color: root.selected ? Theme.onPrimary : Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Pressable {
        anchors.fill: parent
        radius: root.radius
        stateColor: root.selected ? Theme.onPrimary : Theme.text
        onClicked: root.clicked()
    }
}
