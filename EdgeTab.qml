import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.plugin

// A tab in the bottom left corner; hovering it pulls the console out of the frame.
PanelWindow {
    id: win

    required property var backend
    // The selected device's IP; kept as a string so it survives a refresh.
    property string selected: ""
    readonly property var device: backend.peers.find(p => p.TailscaleIPs?.[0] === selected) ?? null
    required property var modelData
    readonly property bool open: backend.openScreen === screen.name
    // One margin on all sides of the content, and between its two columns.
    readonly property int margin: 24
    readonly property int tabHeight: 30
    readonly property int tabWidth: 150
    readonly property int panelWidth: Math.min(960, screen.width - 160)
    readonly property int panelHeight: Math.min(520, screen.height - 200)
    readonly property int fillet: 18
    // Room above for the spring to overshoot into.
    readonly property int headroom: 28
    // Where the tab's top is while open.
    readonly property int top: headroom + fillet
    // The frame's own colour, so the drawer reads as part of it.
    readonly property color shell: Arctic.canvas.hslLightness > 0.5 ? "#f6f5f3" : "#000000"

    screen: modelData
    // Bottom left. Exclusive zone 0 keeps it inside the sidebar and the frame.
    anchors.bottom: true
    anchors.left: true
    implicitWidth: panelWidth + fillet
    implicitHeight: top + tabHeight + panelHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "arctic-tailscale"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Only the tab and the panel take clicks; the rest goes to what is below.
    mask: Region {
        x: 0
        y: win.top + sheet.y
        width: win.tabWidth
        height: win.tabHeight

        Region {
            x: 0
            y: win.top + win.tabHeight + sheet.y
            width: win.panelWidth
            height: win.panelHeight
        }
    }

    function submit(text: string): void {
        if (backend.run(text))
            input.text = "";
    }

    function close(): void {
        if (open)
            backend.openScreen = "";
    }

    onOpenChanged: {
        if (open)
            input.forceActiveFocus();
    }

    // The shell's shared 20 fps clock, only while the drawer is out.
    Ambient {
        id: clock
        active: win.open
    }

    // Where the drawer meets the frame on its right.
    Fillet {
        readonly property real shown: Math.max(0, Math.min(win.fillet, win.panelHeight - sheet.y))
        x: win.panelWidth
        y: win.height - size
        size: shown
        visible: shown > 0.5
        rotation: 270
        color: win.shell
    }

    Item {
        id: sheet
        width: win.width
        height: win.height
        y: win.open ? 0 : win.panelHeight

        Behavior on y {
            SpringAnimation {
                spring: win.open ? 5.2 : 6.5
                damping: win.open ? 0.4 : 0.65
                epsilon: 0.3
            }
        }

        // Hovering the tab opens the drawer, leaving it closes it again. The
        // window's mask keeps this to the tab and the panel. Short delays so
        // brushing past does nothing.
        HoverHandler {
            id: hover
            onHoveredChanged: {
                if (hovered) {
                    closeDelay.stop();
                    openDelay.restart();
                } else {
                    openDelay.stop();
                    closeDelay.restart();
                }
            }
        }
        Timer {
            id: openDelay
            interval: 140
            onTriggered: win.backend.openScreen = win.screen.name
        }
        Timer {
            id: closeDelay
            interval: 350
            onTriggered: win.close()
        }

        // Into the sidebar above the tab, and into the panel beside it.
        Fillet {
            y: win.top - size
            size: win.fillet
            rotation: 270
            color: win.shell
        }
        Fillet {
            x: win.tabWidth
            y: win.top + win.tabHeight - size
            size: win.fillet
            rotation: 270
            color: win.shell
        }

        Rectangle {
            id: tab
            y: win.top
            width: win.tabWidth
            height: win.tabHeight
            topRightRadius: 16
            color: win.shell

            Row {
                anchors.centerIn: parent
                spacing: 8

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: win.backend.backend === "Running" ? Arctic.accent : Arctic.washStrong
                }
                Text {
                    text: "Tailscale"
                    color: tabMouse.containsMouse ? Arctic.accentLight : Arctic.text
                    font.family: Arctic.font
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
            MouseArea {
                id: tabMouse
                anchors.fill: parent
                hoverEnabled: true
                // Opens at once, without waiting for the hover delay.
                onClicked: win.backend.openScreen = win.screen.name
            }
        }

        Rectangle {
            y: win.top + win.tabHeight
            width: win.panelWidth
            // Runs on below the edge so an overshoot shows no gap.
            height: win.panelHeight + win.headroom
            topRightRadius: 26
            color: win.shell

            Grain {
                y: win.panelHeight - height
                width: parent.width
                height: 30
                ink: Qt.alpha(Arctic.accent, 0.45)
                reach: 0.55
                wave: 1
                time: clock.time
            }

            RowLayout {
                x: win.margin
                y: win.margin
                width: parent.width - 2 * win.margin
                // A full margin above the grain along the foot.
                height: win.panelHeight - 2 * win.margin - 16
                spacing: win.margin - 8

                // ---- Devices -----------------------------------------------------
                ColumnLayout {
                    Layout.preferredWidth: 250
                    Layout.maximumWidth: 250
                    Layout.fillHeight: true
                    spacing: Arctic.gap

                    Text {
                        text: "Tailscale"
                        color: Arctic.accentLight
                        font.family: Arctic.pixelFont
                        font.pixelSize: 30
                    }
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
                            readonly property bool picked: win.selected === ip
                            height: 52
                            radius: 18
                            color: picked ? Arctic.accent : rowMouse.containsMouse ? Arctic.tileHover : Arctic.tile

                            Grain {
                                anchors.fill: parent
                                radius: row.radius
                                visible: row.picked || rowMouse.containsMouse
                                ink: row.picked ? Qt.alpha(Arctic.canvas, 0.25) : Qt.alpha(Arctic.accent, 0.4)
                                reach: 0.35
                            }

                            Rectangle {
                                x: 16
                                anchors.verticalCenter: parent.verticalCenter
                                width: 8
                                height: 8
                                radius: 4
                                color: row.picked ? Arctic.canvas : row.modelData.Online ? Arctic.accent : Arctic.washStrong
                            }
                            Column {
                                x: 34
                                width: parent.width - 46
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    width: parent.width
                                    text: win.backend.deviceName(row.modelData)
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: row.picked ? Arctic.canvas : row.modelData.Online ? Arctic.text : Arctic.textDim
                                    font.weight: Font.DemiBold
                                    font.family: Arctic.font
                                    font.pixelSize: 13
                                }
                                Text {
                                    width: parent.width
                                    text: row.ip + " · " + row.modelData.OS + (row.modelData.ExitNode ? " · exit node" : "")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: row.picked ? Qt.alpha(Arctic.canvas, 0.7) : Arctic.textFaint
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

                        Pill {
                            label: "Ping"
                            enabled: !win.backend.busy
                            onClicked: win.backend.run("ping " + win.selected)
                        }
                        Pill {
                            label: "Copy IP"
                            onClicked: Quickshell.clipboardText = win.selected
                        }
                        Pill {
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

                        Pill {
                            label: "Connect"
                            lit: win.backend.backend !== "" && win.backend.backend !== "Running"
                            enabled: !win.backend.busy
                            onClicked: win.backend.run("up")
                        }
                        Pill {
                            label: "Disconnect"
                            enabled: !win.backend.busy
                            onClicked: win.backend.run("down")
                        }
                        Pill {
                            label: "Status"
                            enabled: !win.backend.busy
                            onClicked: win.backend.run("status")
                        }
                        Pill {
                            label: "Netcheck"
                            enabled: !win.backend.busy
                            onClicked: win.backend.run("netcheck")
                        }
                        Pill {
                            label: "Clear"
                            onClicked: win.backend.run("clear")
                        }
                        Pill {
                            label: "Stop"
                            lit: true
                            visible: win.backend.busy
                            onClicked: win.backend.stop()
                        }
                        Pill {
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
                        radius: 14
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
                            Keys.onEscapePressed: win.close()
                        }
                    }
                }
            }
        }
    }
}
