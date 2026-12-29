import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.plugin

FloatingWindow {
    id: win

    required property var backend
    // The selected device's IP; kept as a string so it survives a refresh.
    property string selected: ""
    readonly property var device: backend.peers.find(p => p.TailscaleIPs?.[0] === selected) ?? null

    title: "Tailscale console"
    implicitWidth: 960
    implicitHeight: 600
    color: Arctic.canvas

    onVisibleChanged: {
        if (!visible)
            Qt.callLater(() => backend.open = false);
    }

    function submit(text: string): void {
        if (backend.run(text))
            input.text = "";
    }

    Component.onCompleted: input.forceActiveFocus()

    RowLayout {
        anchors.fill: parent
        anchors.margins: Arctic.padding
        spacing: Arctic.gap

        // ---- Devices -----------------------------------------------------
        ColumnLayout {
            Layout.preferredWidth: 250
            Layout.maximumWidth: 250
            Layout.fillHeight: true
            spacing: Arctic.gap

            Text {
                Layout.fillWidth: true
                text: win.backend.statusError || (win.backend.self ? win.backend.deviceName(win.backend.self) + "  " + (win.backend.self.TailscaleIPs?.[0] ?? "") : "Loading…")
                color: Arctic.text
                font.family: Arctic.font
                font.pixelSize: 14
                wrapMode: Text.Wrap
            }
            Text {
                text: win.backend.backend
                color: win.backend.backend === "Running" ? Arctic.accentLight : Arctic.textDim
                font.family: Arctic.monoFont
                font.pixelSize: 12
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: win.backend.peers

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property string ip: modelData.TailscaleIPs?.[0] ?? ""

                    width: ListView.view.width
                    height: 46
                    radius: 10
                    color: win.selected === ip || rowMouse.containsMouse ? Arctic.tileHover : Arctic.tile

                    Rectangle {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: row.modelData.Online ? Arctic.accent : Arctic.washStrong
                    }
                    Column {
                        x: 30
                        width: parent.width - 38
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            width: parent.width
                            text: win.backend.deviceName(row.modelData)
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: row.modelData.Online ? Arctic.text : Arctic.textDim
                            font.family: Arctic.font
                            font.pixelSize: 13
                        }
                        Text {
                            width: parent.width
                            text: row.ip + " · " + row.modelData.OS + (row.modelData.ExitNode ? " · exit node" : "")
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: Arctic.textFaint
                            font.family: Arctic.monoFont
                            font.pixelSize: 11
                        }
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.selected = win.selected === row.ip ? "" : row.ip
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 4
                visible: win.device !== null

                Button {
                    label: "Ping"
                    enabled: !win.backend.busy
                    onClicked: win.backend.run("ping " + win.selected)
                }
                Button {
                    label: "Copy IP"
                    onClicked: Quickshell.clipboardText = win.selected
                }
                Button {
                    visible: win.device?.ExitNodeOption === true
                    enabled: !win.backend.busy
                    label: win.device?.ExitNode ? "Stop exit node" : "Use as exit node"
                    onClicked: win.backend.run("set --exit-node=" + (win.device.ExitNode ? "" : win.selected))
                }
            }
        }

        // ---- Console -----------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Arctic.gap

            Flow {
                Layout.fillWidth: true
                spacing: 4

                Button {
                    label: "Connect"
                    highlighted: win.backend.backend !== "" && win.backend.backend !== "Running"
                    enabled: !win.backend.busy
                    onClicked: win.backend.run("up")
                }
                Button {
                    label: "Disconnect"
                    enabled: !win.backend.busy
                    onClicked: win.backend.run("down")
                }
                Button {
                    label: "Status"
                    enabled: !win.backend.busy
                    onClicked: win.backend.run("status")
                }
                Button {
                    label: "Netcheck"
                    enabled: !win.backend.busy
                    onClicked: win.backend.run("netcheck")
                }
                Button {
                    label: "Clear"
                    onClicked: win.backend.run("clear")
                }
                Button {
                    label: "Stop"
                    highlighted: true
                    visible: win.backend.busy
                    onClicked: win.backend.stop()
                }
                Button {
                    label: "Open link"
                    visible: win.backend.lastUrl !== ""
                    onClicked: Arctic.openUrl(win.backend.lastUrl)
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Arctic.radius
                color: Arctic.tile

                Flickable {
                    id: scroll
                    anchors.fill: parent
                    anchors.margins: Arctic.padding
                    clip: true
                    contentWidth: Math.max(width, output.implicitWidth)
                    contentHeight: output.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    // New output scrolls into view.
                    onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
                    onHeightChanged: contentY = Math.max(0, contentHeight - height)

                    TextEdit {
                        id: output
                        text: win.backend.lines.join("\n")
                        textFormat: TextEdit.PlainText
                        readOnly: true
                        selectByMouse: true
                        color: Arctic.text
                        selectionColor: Arctic.accent
                        font.family: Arctic.monoFont
                        font.pixelSize: 12
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: 10
                color: Arctic.tile

                Text {
                    id: prompt
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "tailscale"
                    color: Arctic.accentLight
                    font.family: Arctic.monoFont
                    font.pixelSize: 13
                }
                TextInput {
                    id: input
                    property int historyIndex: -1

                    anchors.left: prompt.right
                    anchors.right: parent.right
                    anchors.margins: 10
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    color: Arctic.text
                    selectionColor: Arctic.accent
                    font.family: Arctic.monoFont
                    font.pixelSize: 13

                    function recall(step: int): void {
                        const h = win.backend.history;
                        const from = historyIndex < 0 ? h.length : historyIndex;
                        const to = Math.max(0, Math.min(h.length, from + step));
                        historyIndex = to === h.length ? -1 : to;
                        text = h[to] ?? "";
                    }

                    onAccepted: {
                        historyIndex = -1;
                        win.submit(text);
                    }
                    Keys.onUpPressed: recall(-1)
                    Keys.onDownPressed: recall(1)
                    Keys.onEscapePressed: win.backend.open = false
                }
            }
        }
    }
}
