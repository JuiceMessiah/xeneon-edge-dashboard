import QtQuick

Text {
    property real size: 18
    font.family: Theme.font
    font.pixelSize: size
    color: Theme.text
    elide: Text.ElideRight
}
