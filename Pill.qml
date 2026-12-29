import QtQuick
import qs.plugin

// The shell's dithered pill: grain along the foot that climbs on hover, a
// solid face for the main action.
Rectangle {
    id: root

    property string label: ""
    property bool lit: false
    signal clicked

    readonly property bool hovered: mouse.containsMouse && enabled

    implicitWidth: text.implicitWidth + 28
    implicitHeight: 32
    radius: 11
    color: lit ? Arctic.accent : hovered ? Arctic.washStrong : Arctic.wash
    opacity: enabled ? 1 : 0.4
    scale: mouse.pressed ? 0.94 : hovered ? 1.02 : 1

    Behavior on scale {
        NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2 }
    }

    Grain {
        anchors.fill: parent
        radius: root.radius
        ink: root.lit ? Qt.alpha(Arctic.canvas, 0.3) : Qt.alpha(Arctic.accent, root.hovered ? 0.6 : 0.4)
        reach: root.hovered ? 0.46 : 0.3
        Behavior on reach {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
    }

    Text {
        id: text
        anchors.centerIn: parent
        text: root.label
        color: root.lit ? Arctic.canvas : Arctic.text
        font.family: Arctic.font
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
