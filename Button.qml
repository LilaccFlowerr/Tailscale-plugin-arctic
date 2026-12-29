import QtQuick
import qs.plugin

Rectangle {
    id: root

    property string label: ""
    property bool highlighted: false
    signal clicked

    implicitWidth: text.implicitWidth + 24
    implicitHeight: 32
    radius: 10
    opacity: enabled ? 1 : 0.4
    color: highlighted ? Arctic.accent : mouse.containsMouse ? Arctic.tileHover : Arctic.tile

    Text {
        id: text
        anchors.centerIn: parent
        text: root.label
        color: root.highlighted ? Arctic.canvas : Arctic.text
        font.family: Arctic.font
        font.pixelSize: 13
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
