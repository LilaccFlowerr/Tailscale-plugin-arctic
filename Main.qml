import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.plugin

// State and processes live here, so output and running commands survive
// closing the console.
Scope {
    id: root

    required property PluginContext plugin

    // Name of the screen whose drawer is out, "" when all are closed.
    property string openScreen: ""
    readonly property bool open: openScreen !== ""
    // Parsed `tailscale status --json`, or null when it could not be read.
    property var status: null
    property string statusError: ""
    property var lines: ["Type a tailscale command, for example: status, ping <device>, netcheck.", "'help' lists all commands, 'clear' empties the screen."]
    property var history: []
    property string lastUrl: ""
    readonly property bool busy: command.running

    readonly property string backend: status?.BackendState ?? ""
    readonly property var self: status?.Self ?? null
    readonly property var peers: {
        const all = Object.values(status?.Peer ?? {});
        return all.sort((a, b) => (b.Online - a.Online) || deviceName(a).localeCompare(deviceName(b)));
    }

    function deviceName(d): string {
        // HostName is "localhost" on Android; the DNS name is always useful.
        return (d?.DNSName ?? "").split(".")[0] || (d?.HostName ?? "");
    }

    function append(text: string): void {
        const next = lines.concat(String(text).replace(/\x1b\[[0-9;]*[A-Za-z]/g, ""));
        lines = next.length > 2000 ? next.slice(next.length - 2000) : next;
        const url = /https:\/\/\S+/.exec(text);
        if (url)
            lastUrl = url[0];
    }

    // Splits like a shell does for quotes, but nothing is ever run by a shell.
    function split(text: string): var {
        const out = [];
        const re = /"([^"]*)"|'([^']*)'|(\S+)/g;
        let m;
        while ((m = re.exec(text)) !== null)
            out.push(m[1] ?? m[2] ?? m[3]);
        return out;
    }

    function run(text: string): bool {
        const args = split(text);
        if (args[0] === "tailscale")
            args.shift();
        if (args.length === 0)
            return false;
        if (args[0] === "clear") {
            lines = [];
            lastUrl = "";
            return true;
        }
        if (busy) {
            append("A command is still running. Press Stop first.");
            return false;
        }
        history = history.concat(text).slice(-100);
        append("$ tailscale " + args.join(" "));
        if (args[0] === "ssh" || args[0] === "nc") {
            append("'" + args[0] + "' needs a real terminal. Run it there.");
            return true;
        }
        if (args[0] === "help")
            args[0] = "--help";
        command.command = ["tailscale"].concat(args);
        command.running = true;
        return true;
    }

    function stop(): void {
        command.running = false;
    }

    function focusedScreen(): string {
        return Hyprland.focusedMonitor?.name ?? Quickshell.screens[0].name;
    }

    function refresh(): void {
        if (!statusProc.running)
            statusProc.running = true;
    }

    Process {
        id: command

        stdout: SplitParser {
            onRead: data => root.append(data)
        }
        stderr: SplitParser {
            onRead: data => root.append(data)
        }
        onExited: (code, exitStatus) => {
            if (code !== 0)
                root.append("(exit " + code + ")");
            root.refresh();
        }
    }

    Process {
        id: statusProc

        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.status = JSON.parse(text);
                    root.statusError = "";
                } catch (e) {
                    root.status = null;
                    root.statusError = "Could not read the status. Is tailscaled running?";
                }
            }
        }
    }

    // Often while open; now and then while closed, for the dot on the tab.
    Timer {
        interval: root.open ? 5000 : 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    IpcHandler {
        target: "tailscale"

        function toggle(): void {
            root.openScreen = root.open ? "" : root.focusedScreen();
        }
        function open(): void {
            root.openScreen = root.focusedScreen();
        }
        function close(): void {
            root.openScreen = "";
        }
    }

    Variants {
        model: Quickshell.screens

        EdgeTab {
            backend: root
        }
    }
}
