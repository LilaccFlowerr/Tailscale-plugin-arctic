# Tailscale for Arctic Shell

A pull-out tab in the bottom left corner, in the shell's own style: a console with your tailnet's devices, quick actions (connect,
disconnect, status, netcheck, ping, exit node) and a prompt that runs any
`tailscale` command.

## Install

    python3 ~/arctic/arctic-shell/scripts/plugins-io.py dev ~/plugins/tailscale

Enable it in **Settings → Plugins**, then hover over the **Tailscale** tab in the bottom left of any screen.

## Open from a keybind

    qs -p ~/.local/share/arctic/shell/shell.qml ipc call tailscale toggle

## Permissions

Commands run without a shell and only ever start `tailscale`. Changing settings
without root needs you to be the operator, once:

    sudo tailscale set --operator=$USER

`ssh` and `nc` need a real terminal and are not run here.
