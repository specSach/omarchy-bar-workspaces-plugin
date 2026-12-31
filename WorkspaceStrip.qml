import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "WorkspaceModel.js" as Apps
import "." as Local

BarWidget {
  id: root
  moduleName: "omarchy.workspaces"
  readonly property bool acceptsUnderFullscreen: true

  // Every monitor has workspaces 1-10 of its own, which Hyprland numbers in a
  // block of ten per monitor: 1-10, 11-20, and so on (see
  // default/hypr/monitor-workspaces.lua). Each bar shows its own monitor's block,
  // numbered 1-10, and the one that monitor shows, whichever monitor has focus.
  readonly property int slots: 10

  readonly property var monitor: {
    var window = root.QsWindow.window
    var screen = window ? window.screen : null
    return screen ? Hyprland.monitorFor(screen) : Hyprland.focusedMonitor
  }
  readonly property string monitorName: root.monitor ? root.monitor.name : ""

  // Connector -> block, from the file Hyprland keeps them in.
  property var blocks: ({})

  function readBlocks(text) {
    var next = {}
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var fields = lines[i].split("\t")
      if (fields.length >= 3 && fields[1] !== "") next[fields[1]] = parseInt(fields[0], 10)
    }
    root.blocks = next
  }

  FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/monitors/workspaces"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.readBlocks(text())
    onLoadFailed: root.readBlocks("")
  }

  function blockOf(id) {
    return Math.floor((id - 1) / root.slots)
  }

  function slotOf(id) {
    return (id - 1) % root.slots + 1
  }

  function activeWorkspaceId() {
    return root.monitor && root.monitor.activeWorkspace ? root.monitor.activeWorkspace.id : -1
  }

  // Until Hyprland has written the file, the workspace a monitor shows is in
  // its own block.
  readonly property int block: {
    var block = root.blocks[root.monitorName]
    if (block !== undefined) return block
    var active = root.activeWorkspaceId()
    return active > 0 ? root.blockOf(active) : 0
  }

  readonly property var workspaceIndex: {
    const result = new Map()
    for (const ws of Hyprland.workspaces.values) result.set(ws.id, ws)
    return result
  }
  function workspaceById(id) { return workspaceIndex.get(id) || null }

  // The first five of the monitor's own, and any of the rest that exist. After
  // them come workspaces that are only visiting: those of a monitor that is
  // unplugged, which had no room to join this one's.
  function workspaceIds() {
    var base = root.block * root.slots
    var dynamic = root.setting("dynamic", false)
    var ids = dynamic ? [] : [base + 1, base + 2, base + 3, base + 4, base + 5]
    var guests = []
    var values = Hyprland.workspaces.values

    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id <= 0) continue
      if (root.blockOf(id) === root.block) {
        if (dynamic && id !== root.activeWorkspaceId() && !values[i].toplevels.values.length) continue
        if (ids.indexOf(id) === -1) ids.push(id)
      } else if (values[i].monitor && values[i].monitor.name === root.monitorName) {
        guests.push(id)
      }
    }

    if (dynamic) {
      for (let n = base + 1; n <= base + root.slots; n++) {
        if (!ids.includes(n)) { ids.push(n); break }
      }
    }
    ids.sort(function(left, right) { return left - right })
    guests.sort(function(left, right) { return left - right })
    return ids.concat(guests)
  }

  function dispatch(expression) {
    Hyprland.dispatch(expression)
  }

  function focusWorkspace(id) {
    if (root.blockOf(id) === root.block) {
      root.dispatch("o.workspaces.focus(" + root.slotOf(id) + ", " + JSON.stringify(root.monitorName) + ")")
    } else {
      root.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })")
    }
  }

  // A wheel notch moves one entry along the row, and a touchpad adds up its
  // smaller deltas until they make a notch's worth.
  property real wheelAccumulator: 0

  function scrollWorkspaces(delta) {
    var wheel = Util.wheelSteps(root.wheelAccumulator, delta)
    root.wheelAccumulator = wheel.remainder
    if (wheel.steps === 0) return

    // Holds at either end rather than wrapping, so a touchpad swipe that runs
    // long stops on the last workspace.
    var ids = root.ids
    var index = ids.indexOf(root.activeWorkspaceId())
    if (index === -1) return
    var target = ids[Util.clamp(index - wheel.steps, 0, ids.length - 1)]
    if (target !== ids[index]) root.focusWorkspace(target)
  }

  // Read the open card's actual Hyprland ID, independent of focus and of
  // the monitor-local digit. Moving into the popup keeps the same target.
  readonly property int modeWorkspace: menu?.open && menu.target ? menu.target.modelData : -1
  onModeWorkspaceChanged: showMenuMode()
  property string menuMode: ""
  property bool modeStale: false

  function modeGlyph(mode) {
    if (mode === "scrolling") return "󰝥"
    if (mode === "floating") return "󰔶"
    return "󱓻"
  }

  // A layout only changes through the layout commands, which ask for a refresh,
  // or a config reload, so each workspace's mode is read once and cached rather
  // than running the script on every workspace switch.
  property var modeCache: ({})
  property int modeGeneration: 0
  property int modeProcWorkspace: -1
  property int modeProcGeneration: 0

  function showMenuMode() {
    const id = root.modeWorkspace
    root.menuMode = root.modeCache[id] || ""
    if (id > 0 && !root.menuMode) readMode()
  }

  function readMode() {
    if (modeProc.running) {
      root.modeStale = true
      return
    }
    var id = root.modeWorkspace
    if (id <= 0) return
    root.modeProcWorkspace = id
    root.modeProcGeneration = root.modeGeneration
    modeProc.command = ["omarchy-hyprland-workspace-layout-current", String(id)]
    modeProc.running = true
  }

  function refresh() {
    root.modeCache = ({})
    root.modeGeneration++
    showMenuMode()
  }

  // The layout commands act on the focused workspace, so a click on another
  // monitor's bar focuses that monitor first.
  function cycleLayout() {
    if (!root.bar) return
    var command = "omarchy-hyprland-workspace-layout-toggle"
    if (root.monitor && !root.monitor.focused) {
      command = "hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ monitor = \"" + root.monitorName + "\" })") + " >/dev/null && " + command
    }
    root.bar.run(command)
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      if (name === "configreloaded") root.refresh()
      // Quickshell credits every workspace switch to the focused monitor, as
      // the event doesn't say which one switched, and misses the workspace a
      // monitor falls back to when its own is moved away. Moving workspaces
      // between monitors switches the others, so ask Hyprland for the truth.
      // A workspace that changes number is only learned by asking too. Every
      // bar shares what Hyprland answers, so one asks after a plain switch.
      var switched = name === "workspacev2" && root.monitor !== null && root.monitor.focused
      if (switched || name === "moveworkspacev2" || name === "changeworkspaceid") {
        Qt.callLater(root.refreshTopology)
      }
    }
  }

  function refreshTopology() {
    Hyprland.refreshMonitors()
    Hyprland.refreshWorkspaces()
  }

  Process {
    id: modeProc
    stdout: StdioCollector {
      onStreamFinished: {
        var mode = text.trim()
        // A read that started before a refresh may predate the change.
        if (!mode || root.modeProcGeneration !== root.modeGeneration) return
        root.modeCache[root.modeProcWorkspace] = mode
        if (root.modeProcWorkspace === root.modeWorkspace) root.menuMode = mode
      }
    }
    onExited: {
      if (!root.modeStale) return
      root.modeStale = false
      // Deferred: the process still reports running while it signals exit.
      Qt.callLater(root.showMenuMode)
    }
  }

  // Super + L and the default layout change the mode without a focus change,
  // so they ask every bar to read it again.
  ShellIpc {
    target: "omarchy.workspaces"

    function refresh(): void { root.broadcast("refresh") }
  }

  readonly property var aliases: Apps.aliases(DesktopEntries.applications.values)

  function entryFor(id) {
    const direct = aliases.get(id) || DesktopEntries.heuristicLookup(id)
    if (direct) return direct
    return id.startsWith("chrome-") ? aliases.get(id.split("__")[0] + "__") : null
  }

  Local.IconTheme { id: icons }
  function iconFor(app) { return icons.iconFor(app) }

  // Avoid rebuilding every delegate on a compositor refresh.
  readonly property string idKey: workspaceIds().join(",")
  readonly property var ids: idKey ? idKey.split(",").map(Number) : []
  ListModel { id: desks }
  function syncDesks() {
    if (menuTarget && !ids.includes(menuTarget.modelData)) close()
    Apps.reconcile(desks, ids.map(id => ({uid: String(id), workspaceId: id})))
    Qt.callLater(pointer.retarget)
  }
  Component.onCompleted: syncDesks()
  onIdKeyChanged: Qt.callLater(syncDesks)
  readonly property int inset: Math.min(Style.space(3), Math.floor(barSize / 6))
  // Keep the pitch integral and independent of the output scale. Only the
  // artwork is snapped; pointer targets and animated layout stay continuous.
  readonly property real dpr: root.QsWindow.window?.devicePixelRatio || 1
  readonly property int iconExtent: Math.max(8, Math.min(Style.space(14), barSize - inset * 2 - Style.space(2)))
  readonly property real iconSize: Math.round(iconExtent * dpr) / dpr
  readonly property int pitch: iconExtent + Style.space(3)
  function snap(position, origin) {
    return Math.round((origin + position) * dpr) / dpr - origin
  }
  readonly property int maxIcons: Util.clamp(Math.floor(Number(setting("maxIcons", 3))) || 3, 1, 5)
  // The plugin API exposes sections, not other widgets' measured bounds.
  // Reserve the centered clock, its neighbours and other edge widgets.
  readonly property int stripBudget: {
    const win = root.QsWindow.window
    const screen = win ? win.screen : null
    const span = screen ? (root.vertical ? screen.height : screen.width) : 1440
    const layout = (bar && bar.layoutConfig) || {}
    const end = fixedEdge === "end"
    const siblings = Math.max(0, (layout[end ? "right" : "left"] || []).length - 1)
    const neighbours = (layout[end ? "centerEnd" : "centerBegin"] || []).length
    const center = (layout.center || []).length
    const reserve = Style.space(24 + (vertical ? 24 : 70) * center + (neighbours + siblings) * (vertical ? 28 : 40))
    return Math.max(0, Math.floor(span / 2) - reserve)
  }
  readonly property real stripPadding: Style.spaceReal(1.5)
  readonly property int guestGap: ids.some((id, i) => i > 0 && blockOf(id) !== block && blockOf(ids[i - 1]) === block)
    ? Style.space(6) : 0
  readonly property real contentBudget: stripBudget - stripPadding - guestGap
  readonly property int cellBudget: Math.floor(contentBudget / Math.max(ids.length, 1))
  readonly property int gap: Util.clamp(cellBudget - Style.space(24), Style.space(2), Style.space(5))
  readonly property int numberSize: Util.clamp(cellBudget - gap, Style.space(16), Style.space(24))
  readonly property var capacities: {
    const room = contentBudget - ids.length * numberSize - Math.max(0, ids.length - 1) * gap
    const counts = ids.map(() => 0)
    for (const child of grid.children) {
      if (!(child instanceof Local.Capsule)) continue
      const i = ids.indexOf(child.modelData)
      if (i >= 0) counts[i] = child.appCount
    }
    return Apps.slots(counts, Math.floor(room / pitch), maxIcons, ids.indexOf(activeWorkspaceId()))
  }

  Local.ThemePalette { id: palette }
  readonly property alias colors: palette
  readonly property color emptyInk: root.bar ? root.bar.barForeground : palette.ink
  function currentWindow() {
    const active = ToplevelManager.activeToplevel
    return (active && Hyprland.toplevels.values.find(w => w.wayland === active))
      || Hyprland.activeToplevel || null
  }

  function activate(win) {
    close()
    if (!win || !Hyprland.toplevels.values.includes(win)) return
    const addr = Apps.addressOf(win)
    if (addr) dispatch('hl.dsp.focus({ window = "' + addr + '" })')
    else if (win.wayland) win.wayland.activate()
  }

  function moveWindow(win, target) {
    const addr = Apps.addressOf(win)
    if (!addr || !Hyprland.toplevels.values.includes(win) || !ids.includes(target)
        || !win.workspace || win.workspace.id === target) return
    close()
    const source = workspaces.itemAt(ids.indexOf(win.workspace.id))
    const destination = workspaces.itemAt(ids.indexOf(target))
    if (source && source.modelData === win.workspace.id && destination && destination.modelData === target) {
      const app = source.apps.find(a => a.windows.includes(win))
      if (app) preview.land(app, source, destination)
    }
    dispatch('hl.dsp.window.move({ workspace = "' + target + '", follow = false, window = "' + addr + '" })')
  }

  property real windowWheel: 0
  function cycleWindow(delta) {
    const step = Util.wheelSteps(windowWheel, delta)
    windowWheel = step.remainder
    if (!step.steps) return
    const item = workspaces.itemAt(ids.indexOf(activeWorkspaceId()))
    if (!item || !item.shown) return
    const windows = []
    for (const app of item.apps) for (const win of app.windows) windows.push(win)
    if (windows.length > 1) activate(Apps.nextWindow(windows, currentWindow(), -step.steps))
  }

  // Allow the pointer to cross the gap between the capsule and the menu.
  property var hovered: null
  property var menuTarget: null
  property bool menuRequested: false
  readonly property var menu: menuLoader.item
  readonly property var dragWindow: pointer.dragging && pointer.valid ? pointer.candidate : null
  readonly property bool available: !!bar && !bar.barHidden && !bar.sessionLocked && !underFullscreen
  onAvailableChanged: if (!available) { close(); pointer.resetPress(); hovered = null }
  function close() {
    enterDelay.stop()
    leaveDelay.stop()
    menuRequested = false
    if (!menu || !menu.visible) menuTarget = null
  }
  function showMenu(item) {
    enterDelay.stop()
    leaveDelay.stop()
    if (!available || !item || !item.occupied || dragWindow || !ids.includes(item.modelData)) {
      close()
      return
    }
    unloadMenu.stop()
    if (!menu) {
      menuLoader.setSource(Qt.resolvedUrl("WindowMenu.qml"), {
        controller: root, target: Qt.binding(() => root.menuTarget)
      })
      if (!menu) return
    }
    menuTarget = item
    menuRequested = true
  }
  onHoveredChanged: {
    enterDelay.stop()
    if (hovered) {
      leaveDelay.stop()
      if (pointer.pressed || dragWindow || !available) return
      if (menuRequested && menuTarget === hovered) return
      if (!hovered.occupied || !setting("hoverMenu", true)) close()
      else if (menu?.visible || menuRequested) showMenu(hovered)
      else enterDelay.restart()
    } else if (menuRequested) leaveDelay.restart()
  }
  Timer { id: enterDelay; interval: 420; onTriggered: root.showMenu(root.hovered) }
  Timer {
    id: leaveDelay
    interval: 230
    onTriggered: if (!root.menu?.containsMouse && !root.hovered) root.close()
  }
  // Avoid constructing a PopupWindow, a list and translation watchers on
  // every monitor at startup. Reuse the card during rapid hover changes.
  Loader { id: menuLoader }
  Timer {
    id: unloadMenu
    interval: 1200
    onTriggered: if (!root.menuRequested && !root.menu?.visible) menuLoader.source = ""
  }
  Connections {
    target: root.menu
    function onVisibleChanged() {
      if (!root.menu?.visible && !root.menuRequested) {
        root.menuTarget = null
        unloadMenu.restart()
      }
    }
    function onContainsMouseChanged() {
      if (root.menu?.containsMouse) leaveDelay.stop()
      else if (root.menuRequested && !root.hovered) leaveDelay.restart()
    }
  }

  implicitWidth: root.vertical ? barSize : grid.implicitWidth + stripPadding
  implicitHeight: root.vertical ? grid.implicitHeight : barSize
  Grid {
    id: grid
    columns: root.vertical ? 1 : Math.max(1, desks.count)
    spacing: root.gap
    onPositioningComplete: if (pointer.containsMouse || pointer.pressed) Qt.callLater(pointer.retarget)
    Repeater {
      id: workspaces
      model: desks
      Local.Capsule { controller: root }
    }
  }

  // Omarchy reserves left drags for reordering entire bar widgets.
  MouseArea {
    id: pointer
    anchors.fill: parent
    acceptedButtons: Qt.RightButton | Qt.MiddleButton
    hoverEnabled: true
    cursorShape: root.dragWindow ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    property var pressedItem: null
    property var candidate: null
    property bool dragging: false
    readonly property bool valid: !!candidate && !!pressedItem && !!candidate.workspace
      && candidate.workspace.id === pressedItem.modelData && root.ids.includes(pressedItem.modelData)
      && Hyprland.toplevels.values.includes(candidate)
    // Drop the preview immediately, but do not modify the inputs of the
    // valid binding from its own change handler.
    property bool canceledDrag: false
    onValidChanged: if (!valid && dragging) { canceledDrag = true; dragging = false }
    property point start
    function at(x, y) {
      if (x < 0 || y < 0 || x >= width || y >= height) return null
      const item = grid.childAt(x, y)
      return item instanceof Local.Capsule && root.ids.includes(item.modelData) ? item : null
    }
    function retarget() { root.hovered = containsMouse || pressed ? at(mouseX, mouseY) : null }
    onEntered: root.hovered = at(mouseX, mouseY)
    onExited: root.hovered = null
    onPositionChanged: mouse => {
      root.hovered = at(mouse.x, mouse.y)
      if (valid && !canceledDrag && !dragging && Math.hypot(mouse.x - start.x, mouse.y - start.y) > Style.space(5)) {
        dragging = true
        root.close()
      }
    }
    onPressed: mouse => {
      root.close()
      resetPress()
      start = Qt.point(mouse.x, mouse.y)
      pressedItem = at(mouse.x, mouse.y)
      const app = mouse.button === Qt.RightButton && pressedItem && root.setting("dragWindows", true)
        ? pressedItem.appAt(pointer, mouse.x, mouse.y) : null
      if (app) {
        const current = root.currentWindow()
        candidate = app.windows.includes(current) ? current : app.windows[0]
        preview.prepare(app)
      }
    }
    function resetPress() {
      dragging = false
      canceledDrag = false
      candidate = null
      pressedItem = null
    }
    onCanceled: resetPress()
    onReleased: mouse => {
      if (canceledDrag || !root.available) { resetPress(); return }
      const item = at(mouse.x, mouse.y)
      if (item && root.dragWindow && mouse.button === Qt.RightButton) root.moveWindow(root.dragWindow, item.modelData)
      else if (item && item === pressedItem) {
        if (mouse.button === Qt.MiddleButton && root.setting("middleMove", true) && item.overNumber(pointer, mouse.x, mouse.y))
          root.moveWindow(root.currentWindow(), item.modelData)
        else if (mouse.button === Qt.RightButton) root.showMenu(item)
      }
      resetPress()
    }
    onWheel: wheel => {
      root.close()
      const delta = wheel.angleDelta.y || wheel.angleDelta.x
      if ((wheel.modifiers & Qt.ShiftModifier) && root.setting("shiftWheel", true)) root.cycleWindow(delta)
      else root.scrollWorkspaces(delta)
    }
  }

  // Keep the drag preview inside the bar surface. It never grabs input.
  Local.DragPreview {
    id: preview
    host: root
    pointerArea: pointer
  }
}
