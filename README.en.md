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

**Shift + right-click a number** or run `omarchy-shell bar.workspaces_nt settings`. Select **EN** at the top. Press `Esc` to dismiss the editor or run `omarchy-shell bar.workspaces_nt close`.

![Workspace settings and preview](docs/settings-en.png)

### Add a menu entry

For **Appearance → Menu Bar → Workspace Settings**, insert this entry into the object in `~/.config/omarchy/extensions/omarchy-menu.jsonc`. Separate existing entries with a comma. The Git installer leaves your menu file alone.

```json
"appearance.top-bar.workspaces_nt": {
  "icon": "󰍹",
  "label": "Workspace Settings",
  "description": "Workspaces · Настройки рабочих столов",
  "aliases": ["workspaces", "рабочие столы"],
  "when": "[[ -f ~/.config/omarchy/plugins/bar.workspaces_nt/settings/Settings.qml ]]",
  "action": "omarchy-shell bar.workspaces_nt settings"
}
```

### First steps

1. **My presets → Save current** keeps your starting point. `Original` restores the classic 2.1.3 look. Try `Laptop` to save space, `Developer` for more icons, `Gaming` to avoid accidental switches or `Presentation` to hide titles and suppress hover cards.
2. **Appearance** lets you change styles, sizes and colors. Choose a theme swatch or type `#RRGGBB`. Icons default to 14 px on the bar and 24 px in the popup. Bar height limits the actual icon size.
3. **Workspaces**: Standard shows 1–5 plus existing workspaces. Fixed keeps a chosen number of slots. Dynamic shows active and occupied workspaces plus an optional free slot. Occupied and active workspaces remain accessible in all modes. The width cap is a percentage of the screen; `0` means automatic. Numbers take priority over icons when space is tight.
4. **Icons → App rule**: choose a running app or type its `appId`. Hide or prioritize the icon, or enter a theme icon name such as `firefox`. Clear the name to restore the default. Hidden applications remain in the card.
5. **Window cards**: right-click a row or click `•••` to move that window, copy its title using `wl-copy`, or close it if enabled. Closing is off by default. When the list exceeds the visible row count, click the search icon and use the arrow keys and `Enter`. Privacy hides titles, disables title copying and limits search to application names.
6. **Controls and Motion**: adjust clicks, wheel sensitivity, drag threshold and transitions. Use `Ctrl + P` to replay the transition. System reduced motion takes precedence.

The preview uses sample windows. Click a workspace or change scenarios without moving real windows. Edits save automatically after a short pause or when you release a slider. Click a value to type a number, right-click a field to reset it. Search via `Ctrl + F` by English or Russian label or technical key. `Ctrl + 1…9` switches sections. `Ctrl + Z` and `Ctrl + Shift + Z` undo and redo changes during the current session.

### Profiles and recovery

Use **Monitors** to bind a saved preset to an output. The editor changes global settings. To edit an assigned preset, apply it, make changes, then use **My presets → ••• → Overwrite with current**. Renaming a preset preserves assignments. Removing it restores global settings for those outputs.

**Export** writes the global profile to `~/.config/omarchy/bar.workspaces_nt.preset.json`. Copy it to the same location on another computer and click **Import**. This excludes language, update preferences, app rules and monitor assignments. For a full backup copy `~/.config/omarchy/bar.workspaces_nt.json`. If the JSON is invalid, repair or restore the file and click the error in the sidebar to reload. **About → Reset all** also removes saved presets and rules.

### Command line

Priority, lowest first: built-in defaults → widget entry in `~/.config/omarchy/shell.json` → editor overrides → monitor preset. To use the CLI again, right-click a field to reset it and select the global profile. Pass `--json` for numbers and booleans so `false` doesn't get stored as a string.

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

![What's new](docs/news-en.png)

**What's new** displays local notes immediately. When settings open, at most once a day, Python 3 checks the latest stable GitHub release and retrieves `releases.json` from its tag. Cached notes in `~/.local/state/omarchy/bar.workspaces_nt.updates.json` remain available offline. Use **Check now** for a manual refresh or disable automatic checks in **About**. No polling runs while settings are closed.

**Update** installs the displayed release after confirmation. It requires a clean Git checkout of this repository on `main`. The updater validates the tag, manifest and staged plugin, then keeps the previous directory and existing settings in `~/.local/state/omarchy/backups/bar.workspaces_nt/update.*/` and restarts the shell. To roll back manually, replace the installed plugin folder with the saved `bar.workspaces_nt` directory and run `omarchy restart shell`.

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
