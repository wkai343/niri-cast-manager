# Niri Cast Manager

[简体中文](README.zh-CN.md) · [Changelog](CHANGELOG.md) · [MIT license](LICENSE)

Niri Cast Manager is a [Dux Modular Shell](https://duxlabs.dev/docs/dms/plugins-overview) (DMS) plugin for managing screencasts on niri. Hover over the bar icon to see the screen name or window title. Click it to switch dynamic targets, clear the video feed or stop a session.

![Window picker with a check mark next to the current dynamic target](docs/windows-en.png)

## Installation

Requires DMS 2.2 or later running on niri. Tested on Fedora 45 with niri 26.04 and DMS 2.2.1.

```sh
plugins="${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins"
mkdir -p "$plugins"
git clone https://github.com/wkai343/niri-cast-manager.git "$plugins/niriCastManager"
dms ipc call plugin-scan scan
```

Enable **Niri Cast Manager** in DMS Settings → Plugins, then add the widget in the bar editor. The icon stays hidden until niri reports a screencast.

The plugin manages sessions that niri exposes to DMS. If an application cannot start a capture, see [niri’s screencasting guide](https://niri-wm.github.io/niri/Screencasting.html).

## Bar icons

| Icon | State | Details |
| :---: | --- | --- |
| ![Screen](docs/icon-screen.png) | Entire screen | Hover for the output name, such as `DP-2`. |
| ![Window](docs/icon-window.png) | Window | Hover for the window title. If unavailable, the tooltip shows the app ID or window number. |
| ![No target](docs/icon-empty.png) | No target | The session is open with no window or screen selected. |
| ![Paused](docs/icon-paused.png) | Paused | niri reports the stream as inactive. |

Active screen shares take priority when several streams are open. Hover to see all targets. Turn off **Show only the icon** to display a short label and the number of additional streams, such as `DP-2 +1`. Vertical bars always show just the icon.

## Switching targets

1. Start sharing in your application and select **niri Dynamic Cast Target** in the system picker.
2. Click the bar icon and open **Windows** or **Screens**.
3. Select a window or an enabled display to switch immediately. You can choose a window on another workspace without moving focus.

Changing tabs leaves the target unchanged. When a screen is shared, the panel opens on **Screens** to keep other window titles out of view. The tooltip and the **Windows** list can still appear in a full-screen capture.

![Screen picker showing output names, resolutions and the current target](docs/screens-en.png)

| Action | Effect |
| --- | --- |
| Select a target | All dynamic streams switch to the selected window or display. |
| Clear target | All dynamic streams go blank while their sessions stay open. Select a target to resume. |
| Stop | Ends the selected PipeWire session and every stream in that session. |

New dynamic streams stay blank until the next target selection.

Choosing a specific window or display in the system picker creates a fixed share. To switch targets, start a new share with **niri Dynamic Cast Target**. The **Stop** button is available only for supported PipeWire sessions.

## Optional window outline

Use **Outline shared windows** in the plugin settings. The default color is `#ff3030`. Thickness defaults to 3 logical pixels and ranges from 1 to 8. No niri configuration changes are required.

Only active PipeWire window shares get an outline. Dock previews, screen shares, paused streams and empty targets have no outline. Previewing another window of the same app leaves the outline on the shared window.

The plugin draws a click-through overlay using the window ID and position reported by niri. The outline hides in overview, on inactive workspaces and when the window position is unavailable. Some older niri builds only report positions for floating windows.

When upgrading from 1.0.0, the plugin removes its old rule from `~/.config/dms/niri-cast-manager.kdl`. You can leave the existing `include` line in place.

![Outline color, thickness and live preview](docs/settings-en.png)

## Optional shortcuts

The plugin leaves keyboard bindings untouched. To use the following shortcuts, add the desired entries from [examples/binds.kdl](examples/binds.kdl) to your niri configuration.

| Example shortcut | Action |
| --- | --- |
| `Mod+F8` | Share the focused window. |
| `Mod+F9` | Share the focused display. |
| `Mod+F10` | Clear the dynamic cast target. |

## Updates and removal

For a Git installation, update the checkout and reload the plugin.

```sh
git -C "${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins/niriCastManager" pull --ff-only
dms ipc call plugins reload niriCastManager
```

To uninstall, disable the plugin, remove the widget from the bar and delete the plugin directory. If you used the 1.0.0 outline, you can also remove the old `include` line and the unused `~/.config/dms/niri-cast-manager.kdl` file.

## Data use

The plugin reads session metadata from niri and PipeWire. It does not record video, store window titles or send telemetry. DMS stores plugin preferences. The overlay keeps window information in memory and leaves the main niri configuration untouched.

## Development

Screenshots use sample sessions. See the [development and release guide](docs/RELEASING.md) for testing and packaging.
