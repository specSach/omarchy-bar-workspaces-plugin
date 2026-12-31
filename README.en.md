# Omarchy Bar Workspaces

[Русский](README.md) · **English**

I built this widget so I could find a window by its app icon even when I forgot which workspace it was on. I kept the numbers where they were: I still use <kbd>Super</kbd> + <kbd>1</kbd>…<kbd>0</kbd> to switch workspaces, and I can pick a specific window with the mouse.

<p align="center">
  <img src="docs/preview-en.png" width="560" alt="Workspace 2 has three app icons and four windows. The popup lists two Zen Browser windows, a Foot terminal and Zed.">
</p>

In the screenshot, two Zen Browser windows share one icon. To jump straight to the documentation, I hover over workspace **2** and pick **Omarchy Manual**. I don't have to switch workspaces first.

[Installation](#installation) · [Controls](#controls) · [Settings](#settings) · [Updates and removal](#updates-and-removal) · [FAQ](#faq)

## Installation

I tested the plugin on **Omarchy 4.6.3** with Hyprland and the built-in Quickshell bar. It uses Omarchy shell components and needs no separate build step.

```bash
omarchy plugin add https://github.com/specSach/omarchy-bar-workspaces-plugin.git --enable
```

Confirm the installation. If Omarchy asks where to place the widget, choose `left` to put it on the left side of the bar. It replaces the built-in `omarchy.workspaces` widget. The plugin ID for the commands below is **`bar.workspaces_nt`**.

If the plugin is already installed but disabled:

```bash
omarchy plugin enable bar.workspaces_nt
```

## Controls

| Action | Result |
|---|---|
| Click another workspace number | Switch to that workspace |
| Click the current workspace number | Cycle through window layouts |
| Click an app icon | Focus a window of that app. Click again to cycle through its windows on that workspace |
| Hover over or right-click an occupied workspace | Show its windows and layout |
| Click a row in the popup | Focus that specific window |
| Click `+N` | Open the full list, including apps that didn't fit on the bar |
| Scroll over the widget | Step through visible workspaces, stopping at either end |
| <kbd>Shift</kbd> + scroll | Cycle through windows on the current workspace |
| Middle-click a number | Send the active window there without following it |
| Right-drag an app icon onto another workspace | Move one window of that app to the destination |

**To move a specific window from a group**, pick it in the popup, then middle-click the destination number. When you drag a grouped icon, the widget moves the active window if it belongs to that group, or the first window in the group otherwise. Release outside a workspace to cancel.

I use the right mouse button for moving windows because Omarchy reserves left-dragging for rearranging widgets on the bar.

### Reading the popup

- **`tiling`**, **`floating`** or **`scrolling`** is the layout of the workspace under the pointer, even when you're on another one. Omarchy calls Hyprland's `dwindle` layout `tiling`.
- **`×2`** next to an app means it has two windows on that workspace. Each is selectable, and the current window is highlighted.
- **`+2`** on the bar means two apps are hidden. When space is tight, the current workspace gets priority. If even the counter doesn't fit, right-click for the full list.

## Settings

I use `omarchy bar set` for configuration. Omarchy stores these options in the widget's entry in `~/.config/omarchy/shell.json`. Pass `--json` for numbers and booleans so `false` doesn't get stored as a string.

| Option | Default | What it does |
|---|---|---|
| `maxIcons` | `3` | Limit app icons per workspace to `1`–`5`. The `+N` counter is separate |
| `dynamic` | `false` | Show occupied workspaces, the current one and the first free slot in the monitor's block instead of always showing 1–5 |
| `hoverMenu` | `true` | Open the popup on hover. Right-click still works when set to `false` |
| `dragWindows` | `true` | Allow right-dragging windows |
| `middleMove` | `true` | Allow middle-clicking to move the active window |
| `shiftWheel` | `true` | Enable window cycling with <kbd>Shift</kbd> + scroll |

**For a smaller bar**, I can limit each workspace to two icons, hide unused numbers and open the popup manually:

```bash
omarchy bar set bar.workspaces_nt maxIcons 2 --json
omarchy bar set bar.workspaces_nt dynamic true --json
omarchy bar set bar.workspaces_nt hoverMenu false --json
```

<details>
<summary>Restore all six defaults</summary>

```bash
omarchy bar set bar.workspaces_nt maxIcons 3 --json
omarchy bar set bar.workspaces_nt dynamic false --json
omarchy bar set bar.workspaces_nt hoverMenu true --json
omarchy bar set bar.workspaces_nt dragWindows true --json
omarchy bar set bar.workspaces_nt middleMove true --json
omarchy bar set bar.workspaces_nt shiftWheel true --json
```

</details>

### Themes and monitors

The widget follows Omarchy's colors and icon set. When you switch themes, each icon stays visible until its replacement is ready. Transitions respect Omarchy's animation setting. The screenshot uses **Catppuccin** with **Papercraft** icons.

Each monitor has its own block of ten workspaces. `0` is the tenth workspace in that block. The widget also supports vertical bars.

## Updates and removal

**Update** a Git-managed installation:

```bash
omarchy plugin update bar.workspaces_nt
```

**Bring back the stock widget** and keep the plugin files:

```bash
omarchy plugin disable bar.workspaces_nt
```

**Remove the plugin files** after disabling it:

```bash
omarchy plugin remove bar.workspaces_nt
```

## FAQ

<details>
<summary>Why does the installer say the plugin ID is already in use?</summary>

Check `omarchy plugin list`. If you installed `bar.workspaces_nt` from Git, use the update command. If you have a local copy, back it up outside `~/.config/omarchy/plugins/` before switching to the Git version. Omarchy won't overwrite an existing plugin with the same ID.

</details>

<details>
<summary>What if the bar still shows the old version after an update?</summary>

Validate the installed copy:

```bash
omarchy plugin validate ~/.config/omarchy/plugins/bar.workspaces_nt
```

If validation succeeds but the bar still shows the old version, restart the shell:

```bash
omarchy restart shell
```

</details>

<details>
<summary>Why do I see a letter instead of an icon?</summary>

If the widget can't find or load an icon, it uses the first letter of the app name. If this keeps happening, please [open an issue](https://github.com/specSach/omarchy-bar-workspaces-plugin/issues) with the app name, icon set and Omarchy version.

</details>

## About the project

I started with [Omarchy's built-in Workspaces widget](https://github.com/omacom/omarchy/blob/v4.6.3/shell/plugins/bar/widgets/Workspaces.qml). The grouping and space allocation logic lives in [WorkspaceModel.js](WorkspaceModel.js), [Capsule.qml](Capsule.qml) draws each workspace, and [WindowMenu.qml](WindowMenu.qml) handles the window list.

Modifications by [specSach](https://github.com/specSach). [MIT license](LICENSE).
