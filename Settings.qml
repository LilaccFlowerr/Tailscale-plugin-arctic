import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.plugin

ColumnLayout {
    id: root

    required property PluginContext plugin
    spacing: Arctic.gap

    Button {
        label: "Open console"
        // Main.qml owns the window; reach it through this shell's own IPC.
        onClicked: Quickshell.execDetached(["qs", "ipc", "--pid", String(Quickshell.processId), "call", "tailscale", "open"])
    }

    Text {
        Layout.fillWidth: true
        text: "Keybind: qs -p ~/.local/share/arctic/shell/shell.qml ipc call tailscale toggle"
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: Arctic.textDim
        font.family: Arctic.monoFont
        font.pixelSize: 12
    }
}
