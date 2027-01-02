# Workspaces NT

[Русский](README.md) · **English** · [By specSach](https://github.com/specSach) · [Changelog](CHANGELOG.md) · [Releases](https://github.com/specSach/omarchy-bar-workspaces-plugin/releases)

Find a window by its app icon, preview the layout of another workspace or right-drag a window there, all from the Omarchy bar. Your usual <kbd>Super</kbd> + <kbd>1</kbd>…<kbd>0</kbd> shortcuts still work.

<p align="center">
  <a href="preview.gif"><img src="preview.png" width="800" alt="Workspaces NT shows two browser windows and a terminal on workspace 2. Click to watch workspace switching and window transfers."></a>
</p>

[Watch Flow and drag-and-drop](preview.gif) · [Installation](#installation) · [Controls](#controls) · [Settings](#settings) · [Updates and removal](#updates-and-removal) · [FAQ](#faq)

<details>
<summary>How to pick a specific window from a group</summary>

<p align="center">
  <img src="docs/preview-en.png" width="560" alt="Workspace 2 has three app icons and four windows. The popup lists two Zen Browser windows, a Foot terminal and Zed.">
</p>

In the screenshot, two Zen Browser windows share one icon. To jump straight to the documentation, I hover over workspace **2** and pick **Omarchy Manual**. I don't have to switch workspaces first.

</details>

## Installation

I tested the plugin on **Omarchy 4.6.3** with Hyprland and the built-in Quickshell bar. It uses Omarchy shell components and needs no separate build step.

**Dependencies.** Install with Git. The widget uses `hyprctl`, Omarchy's own utilities and GNU `find` for icon discovery. Release checks use Python 3. Updating from settings also requires Git and GNU `mv` with `--exchange` support. Copying titles and diagnostic reports requires `wl-copy` from `wl-clipboard`.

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
| <kbd>Alt</kbd> + right-click a workspace | Find, move or swap windows, launch an app or select a temporary profile |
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

**Shift + right-click a number** or run `omarchy-shell bar.workspaces_nt settings`. Select **••• → English** at the top. Press `Esc` to go back or run `omarchy-shell bar.workspaces_nt close`.

![Workspace settings and preview](docs/settings-en.png)

**Simple** puts seven everyday settings in one window. Click **Style**, hover over a thumbnail and check the preview above. Click to apply or press `Esc` to cancel. **Switch**, **Open** and **Move** act only on sample windows. Icon actions appear when icons are visible. **Reset basic settings** resets only these seven options.

**Advanced** opens six sections. The mode is remembered separately from profiles. Switching back to Simple preserves all rules, gestures and monitor assignments. Use `Ctrl + F` to find hidden controls. For example, icon size is hidden in Numbers style.

| Section | Contents |
|---|---|
| Appearance | Styles, colors and icons |
| Workspaces | Labels, width, empty slots and monitors |
| Windows | Cards, map and privacy |
| Controls | Mouse actions, scrolling and motion |
| Automation | Applications, workflows and automatic profiles |
| Profiles | My presets, Overview with favorites, History |

The **•••** menu at the top right holds window search, workspace actions, profile selection, history, help, updates, diagnostics and language. The magnifier next to it searches **settings**.

<details>
<summary>View the style gallery</summary>

![Eight workspace styles with thumbnails](docs/gallery-en.png)

</details>

### Markers and motion

Choose **Empty slots → Dots** or **Dashes**. Hover to reveal the number. The entire slot accepts clicks and drops. An active empty workspace keeps its number and pinned launchers keep their icons.

In Dynamic mode, markers keep the first five slots visible instead of a single free slot. Change this under **Advanced → Workspaces → Persistent slots**. To show only the active and occupied workspaces again, choose Dim and turn off Extra free slot.

**Flow** slides the highlight between workspaces, carries icons across the strip and briefly enlarges a focused app. Transfers may skip the flight when icons or destinations are hidden, across monitors or during bulk operations. **Native** keeps the familiar transitions, **Subtle** uses short fades without travel, and **Instant** turns motion off. Find individual timings and legacy modes under **Advanced → Controls → Motion**. System reduced motion always takes precedence.

![Advanced mode with six sections](docs/advanced-en.png)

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

### Advanced settings

1. **My presets → Save current** keeps your starting point. `Original` restores the classic 2.1.3 look. Try `Laptop` to save space, `Developer` for more icons, `Gaming` to avoid accidental switches or `Presentation` to hide titles and suppress hover cards.
2. **Appearance** lets you change styles, sizes and colors. Choose a theme swatch or type `#RRGGBB`. Icons default to 14 px on the bar and 24 px in the popup. Bar height limits the actual icon size.
3. **Workspaces**: Standard shows 1–5 plus existing workspaces. Fixed keeps a chosen number of slots. Dynamic shows active and occupied workspaces plus an optional free slot. Occupied and active workspaces remain accessible in all modes. The width cap is a percentage of the screen; `0` means automatic. Numbers take priority over icons when space is tight.
4. **Applications → App rule**: choose a running app or type its `appId`. Hide or prioritize the icon, or select a replacement under **System icon**. **Icons** controls the overall order: stable, opening order, alphabetical, position or manual.
5. **Window cards**: choose a list, grid or map. The map can also appear above a list. It uses relative window positions and sizes supplied by Hyprland without taking screenshots. Use the list when geometry is unavailable. Click a map region to focus a window or right-click a grid cell to move it. Closing windows is off by default. Copying titles requires `wl-copy`.
6. **Controls and Motion**: adjust clicks, wheel sensitivity, drag threshold and transitions. Use `Ctrl + P` to replay the transition. System reduced motion takes precedence.

The preview uses sample windows. Click a workspace or change scenarios without moving real windows. Edits save automatically after a short pause or when you release a slider. Click a value to type a number, right-click a field to reset it. Search via `Ctrl + F` by English or Russian label or technical key. `Ctrl + 1…9` switches sections. `Ctrl + Z` and `Ctrl + Shift + Z` undo and redo changes during the current session.

### Find a setting and recover your setup

- **Overview** shows quick settings. Click a star to add a favorite or right-click the star to reorder it. The numbered filter shows differences from `Original` or one of your saved presets.
- Press **F1** for five hands-on examples. Try searching for “small icons”, “slow” or “reset”. Under **About → Hints**, select Detailed to see defaults and setting keys. You can also enable **Remember last page**.
- Choose **History → Save snapshot** before experimenting. Automatic snapshots group edits made in quick succession. Select an entry to compare and preview it, then confirm to restore settings, rules, workflows and automation. Up to 20 snapshots are kept locally in `~/.local/state/omarchy/bar.workspaces_nt.history.json`.

### Find and move windows

Open **Overview → Find window** or **Alt + right-click → Search all displays**. Type part of an app name or window title. The buttons next to the search field cycle through displays and occupied workspaces. Use `↑`/`↓` to select, `Enter` to focus or `Ctrl + M` to pick a destination. `Esc` goes back or closes the panel.

To exchange windows between workspaces 2 and 4, **Alt + right-click 2 → Swap windows with workspace → 4**. Review the direction and window count. After confirmation, **Undo move** appears in workspace actions. Undo covers the last operation on that monitor until shell restart and skips windows that have since closed or moved. Layout selection is available for the active workspace on the focused display.

**Window cards → Privacy** controls the widget, cards and window search. **Hide titles** keeps app names, **Hide apps** anonymizes rows, and **Numbers only** disables cards and hides search results. For individual apps, mark them **Private** in **Applications**, then select **Selective** privacy. Hidden titles cannot be copied from the card. Window contents themselves remain visible.

### Place and pin applications

New windows stay where they open by default. For example, choose **Applications → App rule → Firefox → Placement → eDP-1 · Workspace 2**. Existing windows stay in place. Enable **Follow window** to switch to the destination. Under **Exception**, type a case-insensitive title fragment such as `Meet`. The title is checked as the window appears. Choose **Off** in the placement menu to remove the assignment.

**Pin from application list** adds a dim launcher to a workspace even when the app is closed. Click it to launch the app. Running apps get space first. Check icon limits, visibility and privacy if the pin is missing. Pinning and placement are independent.

### Workflows and automatic profiles

![A workflow with applications assigned to two workspaces](docs/workflows-en.png)

1. Select **Workflows → New**, give it a name, add installed apps and choose a display and workspace for each. Or use **From open windows**. Each workflow stores one destination per application, up to 24 apps and 20 workflows. Documents and tabs are not saved.
2. Optionally assign a saved profile. Click **Run** and confirm. If an app already has a window on the destination, it stays there. Otherwise the workflow moves one existing window or launches the missing application. Disconnected displays are skipped. The widget waits up to 15 seconds for a matching new window. Apps that reuse a window or change `appId` may stay on their original workspace.
3. To switch profiles without launching apps, save a profile under **My presets** and assign a condition in **Automation**. Priority: running application → fullscreen → power saver → display → power source. When a condition ends, the next matching profile takes over. Right-click an assignment to remove it.

### Profiles and recovery

Use **Monitors** to bind a saved preset to an output. The editor changes global settings. To edit an assigned preset, apply it, make changes, then use **My presets → ••• → Overwrite with current**. Renaming a preset preserves assignments. Removing it restores global settings for those outputs.

**Export** writes the global profile to `~/.config/omarchy/bar.workspaces_nt.preset.json`. Copy it to the same location on another computer and click **Import**. This excludes language, update preferences, app rules and monitor assignments. For a full backup copy `~/.config/omarchy/bar.workspaces_nt.json`. If the JSON is invalid, repair or restore the file and click the error in the sidebar to reload. **About → Reset all** also removes saved presets and rules.

### Command line

Priority, lowest first: built-in defaults → widget entry in `~/.config/omarchy/shell.json` → editor overrides → monitor preset → automatic profile → temporary profile. Temporary profiles last until cleared or the shell restarts. To use the CLI again, right-click a field to reset it and select the global profile. Pass `--json` for numbers and booleans.

These commands target the focused monitor. `workflow` immediately runs a previously saved workflow. No shortcuts are installed.

```bash
omarchy-shell bar.workspaces_nt search
omarchy-shell bar.workspaces_nt actions
omarchy-shell bar.workspaces_nt undoMove
omarchy-shell bar.workspaces_nt profiles
omarchy-shell bar.workspaces_nt profile Presentation
omarchy-shell bar.workspaces_nt profile default
omarchy-shell bar.workspaces_nt workflow "Project setup"
```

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
