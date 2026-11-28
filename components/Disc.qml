import QtQuick
import QtQuick.Shapes

// Cover art as a spinning CD (spins while playing, freezes at its angle when paused).
// The art is the fill of an antialiased ring shape (outer circle minus the hole), so the
// edges are smooth; thin Surface2 rims keep dark covers from dissolving into the card.
Item {
    id: root

    property url source
    property bool spinning: false
    readonly property real r: Math.min(width, height) / 2
    readonly property real holeR: r * 0.2

    Item {
        id: disc
        anchors.fill: parent

        Image {
            id: art
            width: root.width
            height: root.height
            source: root.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(root.width * 2, root.height * 2)
            smooth: true
            mipmap: true
            visible: false
            layer.enabled: true // texture provider for the shape fill
            layer.smooth: true
        }
        Rectangle {
            id: blank
            width: root.width
            height: root.height
            visible: false
            layer.enabled: true
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.surface1 }
                GradientStop { position: 1; color: Theme.surface0 }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillRule: ShapePath.OddEvenFill
                fillItem: art.status === Image.Ready ? art : blank
                PathAngleArc { centerX: root.r; centerY: root.r; radiusX: root.r; radiusY: root.r; startAngle: 0; sweepAngle: 360 }
                PathMove { x: root.r + root.holeR; y: root.r }
                PathAngleArc { centerX: root.r; centerY: root.r; radiusX: root.holeR; radiusY: root.holeR; startAngle: 0; sweepAngle: 360 }
            }
            // rims: outer edge, clear-plastic hub, and the hole edge
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.alpha(Theme.surface2, 0.75)
                strokeWidth: 2
                PathAngleArc { centerX: root.r; centerY: root.r; radiusX: root.r - 1; radiusY: root.r - 1; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.alpha(Theme.crust, 0.5)
                strokeWidth: 12
                PathAngleArc { centerX: root.r; centerY: root.r; radiusX: root.holeR + 8; radiusY: root.holeR + 8; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.alpha(Theme.surface2, 0.9)
                strokeWidth: 2
                PathAngleArc { centerX: root.r; centerY: root.r; radiusX: root.holeR + 1; radiusY: root.holeR + 1; startAngle: 0; sweepAngle: 360 }
            }
        }

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: root.height * 0.14
            visible: art.status !== Image.Ready
            text: "music_note"
            size: root.width * 0.18
            color: Theme.overlay1
            filled: true
        }

        RotationAnimation on rotation {
            from: 0
            to: 360
            duration: 9000
            loops: Animation.Infinite
            running: !Theme.reducedMotion
            paused: !root.spinning
        }
    }
}
