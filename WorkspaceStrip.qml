import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "WorkspaceModel.js" as Apps
import "Options.js" as Options
import "." as Local

BarWidget {
  id: root
  moduleName: "omarchy.workspaces"
  readonly property bool acceptsUnderFullscreen: true
  readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy/bar.workspaces_nt.json"
  WatchedFile { id: preferences; path: root.configPath }
  readonly property string diskText: preferences.text
  readonly property var parsed: Options.parse(diskText)
  property var lastGood: Options.blank()
  onParsedChanged: if (parsed) lastGood = parsed
  readonly property var config: parsed || lastGood
  readonly property var baseOpts: Options.resolve(settings,config,monitorName)
  property string temporaryName: ""
  property var temporaryProfile: null
  readonly property string autoName: automation.item?.activeName||""
  readonly property var opts: temporaryProfile ? Object.assign({},baseOpts,temporaryProfile) :
    autoName && config.presets[autoName]?Object.assign({},baseOpts,Options.profile(config.presets[autoName])):baseOpts
  readonly property string overrideName: temporaryName||autoName||config.screens[monitorName]||""
  readonly property var appRules: Object.keys(config.rules)
  readonly property var pinned: appRules.filter(k=>config.rules[k].pinSlot && (!config.rules[k].pinScreen || config.rules[k].pinScreen===monitorName))
  readonly property bool routing: appRules.some(k=>config.rules[k].slot)
  property bool runningTool: false
  Loader {
    id: automation
    active: root.runningTool || (service.enabled && root.routing) || Object.keys(root.config.automatic).length>0
    source: active?Qt.resolvedUrl("Automation.qml"):""
    property var controller: root
  }
  readonly property bool leader: service.enabled
  function logic() {
    runningTool=true
    if (!automation.item) runningTool=false
    return automation.item
  }
  function launchHere(id,workspace) {
    if (locked) return false
    const peers=bar?.moduleWidgets?.(moduleName)||[]
    const first=peers.find(b=>b?.leader)||root
    return first.logic()?.launch(id,workspace)
  }
  function runFlow(name) { if (!locked && Options.name(name) && config.flows[name]) logic()?.run(name) }
  function sessionPreset(name) {
    if (locked) return
    if (!name || name==="default") temporary("",null)
    else if (Options.name(name) && config.presets[name]) temporary(name,config.presets[name])
    else logic()?.builtin(name)
  }
  function pinsFor(id,apps) {
    if (!pinned.length || blockOf(id)!==block) return []
    const result=[]
    for (const key of pinned) {
      const rule=config.rules[key]
      if (rule.pinSlot!==slotOf(id) || rule.policy==="hide" || Apps.masked(opts,config.rules,key) ||
          apps.some(a=>a.id===key || a.key===rule.desktop)) continue
      const entry=desktop(rule.desktop)
      if (entry) result.push({key:"pin:"+key,id:key,icon:entry.icon||"",name:entry.name,windows:[],launch:entry.id})
    }
    return result
  }
  readonly property var opening: opts.sort==="opened"?Hyprland.toplevels.values:[]
  function temporary(name,values) {
    temporaryName=name
    temporaryProfile=values?Options.profile(Object.assign(Options.defaults(),values)):null
    close()
  }
  onOptsChanged: if (opts && opts.privacy==="full" && menuRequested) close()
  function privacyFor(win) {
    const peers=bar?.moduleWidgets?.(moduleName)||[]
    const screen=win.workspace?.monitor?.name || win.monitor?.name
    const owner=peers.find(b=>b?.monitorName===screen)
    return owner?.opts || opts
  }
  function refreshMap() { Hyprland.refreshToplevels() }
  function desktop(id) { return DesktopEntries.byId(id) }
  function installedApps() {
    return DesktopEntries.applications.values.filter(e=>Options.name(e.id)).map(e=>({id:e.id,name:e.name,icon:e.icon||""})).sort((a,b)=>a.name.localeCompare(b.name))
  }
  function screenTargets() {
    const outputs=Quickshell.screens
    const result=[]
    for (const screen of outputs) {
      const base=screen.name===monitorName ? block : blocks[screen.name]
      if (!Number.isInteger(base) || base<0) continue
      for (let i=1;i<=slots;i++) result.push({id:base*slots+i,screen:screen.name,slot:i})
    }
    if (!result.length) for (let i=1;i<=slots;i++) result.push({id:block*slots+i,screen:monitorName,slot:i})
    return result
  }
  function liveWindows() { return Hyprland.toplevels.values }
  function windowsAt(id) { return workspaceById(id)?.toplevels.values || [] }
  property var previousMoves: []
  function movePlan(plan,undo,follow,automatic=false) {
    if (locked) return 0
    const reverse=[]
    for (const step of Apps.moves(plan,liveWindows(),screenTargets())) {
      const w=step.win, addr=Apps.addressOf(w)
      reverse.push({win:w,from:step.to,to:step.from})
      dispatch('hl.dsp.window.move({ workspace = "'+step.to+'", follow = '+(follow?"true":"false")+', window = "'+addr+'" })')
    }
    if (undo) previousMoves=[]
    else if (reverse.length && !follow && !automatic) previousMoves=reverse
    return reverse.length
  }
  function setLayout(id,mode) {
    if (locked || id!==activeWorkspaceId() || !monitor?.focused || !["dwindle","floating","scrolling"].includes(mode)) return
    Quickshell.execDetached(["omarchy-hyprland-workspace-layout-toggle",mode])
  }
  function duration(ms,key) { return Style.duration(Options.duration(opts,ms,key)) }
  readonly property var focusClient: opts.motion==="flow" && available ? currentWindow() : null
  readonly property alias flight: preview
  function hiddenApp(id) {
    return opts.icons==="none" || opts.style==="numbers" || Apps.masked(opts,config.rules,id) || config.rules[id]?.policy==="hide"
  }
  function reread() { preferences.reread() }
  function applications() {
    const result = new Map()
    for (const workspace of Hyprland.workspaces.values)
      for (const app of Apps.group(workspace.toplevels.values, key => root.entryFor(key)))
        if (app.id && Options.name(app.id)) result.set(app.id, app.name)
    return Array.from(result, pair => ({id:pair[0],name:pair[1]}))
  }
  function openSettings() {
    if (!bar || bar.sessionLocked) return
    const bars = typeof bar.moduleWidgets === "function" ? bar.moduleWidgets(moduleName) : [root]
    if (editing || bars.some(b => b?.editing)) return
    close()
    editor.setSource(Qt.resolvedUrl("settings/Settings.qml"), {host:root})
  }
  function searchWindows(id) { tool("search",id) }
  function tool(mode,id,win) {
    if (locked || editing || (id && !ids.includes(id))) return
    if (bar?.moduleWidgets?.(moduleName)?.some(b=>b?.editing)) return
    close()
    finder.setSource(Qt.resolvedUrl("settings/Finder.qml"),{host:root,workspaceId:id||0,mode,subject:win||currentWindow()})
  }
  function endSearch() { finder.source="" }
  Loader { id: finder }
  readonly property bool editing: !!editor.item || !!finder.item
  readonly property bool locked: !!bar?.sessionLocked
  onLockedChanged: if (locked) dismissSettings()
  property string nextTool: ""
  function dismissSettings() {
    endSearch()
    if (editor.item && !editor.item.flush()) return
    editor.source = ""
    const next=nextTool
    nextTool=""
    if (next && !locked && parsed) {
      if (next.startsWith("workflow:")) runFlow(next.slice(9))
      else if (next==="actions") tool(next,activeWorkspaceId())
      else tool(next,0)
    }
  }
  Loader { id: editor }
  function focusedBar() {
    const peers=root.bar?.moduleWidgets?.(root.moduleName)||[]
    return peers.find(b=>b?.monitor?.focused)||root
  }
  ShellIpc {
    id: service
    target: "bar.workspaces_nt"
    function settings(): void { root.focusedBar().openSettings() }
    function search(): void { root.focusedBar().searchWindows(0) }
    function profiles(): void { root.focusedBar().tool("profiles",0) }
    function actions(): void { const b=root.focusedBar(); b.tool("actions",b.activeWorkspaceId()) }
    function profile(name: string): void { root.focusedBar().sessionPreset(name) }
    function workflow(name: string): void { root.focusedBar().runFlow(name) }
    function undoMove(): void { const b=root.focusedBar(); b.movePlan(b.previousMoves,true,false) }
    function close(): void { root.broadcast("dismissSettings") }
  }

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
    const own = new Map()
    var guests = []
    var values = Hyprland.workspaces.values

    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id <= 0) continue
      if (root.blockOf(id) === root.block) {
        own.set(id, values[i].toplevels.values.length > 0)
      } else if (values[i].monitor && values[i].monitor.name === root.monitorName) {
        guests.push(id)
      }
    }

    const list=Options.ids(opts,base,activeWorkspaceId(),own,guests)
    if (pinned.length && opts.privacy!=="full" && opts.icons!=="none" && opts.style!=="numbers") {
      for (const key of pinned) {
        const n=base+config.rules[key].pinSlot
        if (!list.includes(n) && config.rules[key].policy!=="hide" && !Apps.masked(opts,config.rules,key)) list.push(n)
      }
      list.sort((a,b)=>Number(blockOf(a)!==block)-Number(blockOf(b)!==block)||a-b)
    }
    return list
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
  readonly property int modeWorkspace: opts.showLayout && menu?.open && menu.target ? menu.target.modelData : -1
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
      if (name==="movewindowv2" && root.opts.motion==="flow" && root.opts.dragPreview && root.available)
        root.moved(String(event.data))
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
  function iconFor(app) {
    const override = config.rules[app.id]?.icon
    return override ? icons.iconFor({icon:override,id:app.id}) || icons.iconFor(app) : icons.iconFor(app)
  }

  // Avoid rebuilding every delegate on a compositor refresh.
  readonly property string idKey: workspaceIds().join(",")
  readonly property var ids: idKey ? idKey.split(",").map(Number) : []
  ListModel { id: desks }
  function deskFor(id) {
    for (let i=0; i<workspaces.count; i++) {
      const desk=workspaces.itemAt(i)
      if (desk?.workspaceId===id && !desk.closing) return desk
    }
    return null
  }
  function syncDesks() {
    if (menuTarget && !ids.includes(menuTarget.modelData)) close()
    const rows = ids.map(id => ({uid: String(id), workspaceId: id}))
    const animate = available && opts.display==="dynamic" && duration(175,"hideMs")>0
    for (let i=0; i<workspaces.count; i++) {
      const desk=workspaces.itemAt(i)
      if (!desk) continue
      if (ids.includes(desk.workspaceId)) {
        if (desk.closing) desk.revive()
      } else if (animate && desk.length>0 && (desk.closing || preview.destination || transfer)) {
        if (!desk.closing) desk.retire()
        rows.splice(i,0,{uid:String(desk.workspaceId),workspaceId:desk.workspaceId})
      }
    }
    Apps.reconcile(desks,rows)
    if (preview.destination) Qt.callLater(preview.settle)
    Qt.callLater(pointer.retarget)
  }
  Component.onCompleted: syncDesks()
  onIdKeyChanged: Qt.callLater(syncDesks)
  readonly property int inset: Math.max(0, Math.floor((barSize - Style.space(opts.height)) / 2))
  // Keep the pitch integral and independent of the output scale. Only the
  // artwork is snapped; pointer targets and animated layout stay continuous.
  readonly property real dpr: root.QsWindow.window?.devicePixelRatio || 1
  readonly property int iconExtent: Math.max(8, Math.min(Style.space(opts.iconSize), barSize - inset * 2 - Style.space(2)))
  readonly property real iconSize: Math.round(iconExtent * dpr) / dpr
  readonly property int pitch: iconExtent + Style.space(opts.iconGap)
  function snap(position, origin) {
    return Math.round((origin + position) * dpr) / dpr - origin
  }
  readonly property int maxIcons: opts.maxIcons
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
    return Math.max(0, Math.min(Math.floor(span / 2) - reserve,opts.maxWidth ? Math.floor(span*opts.maxWidth/100) : span))
  }
  readonly property real stripPadding: Style.spaceReal(1.5)
  readonly property int guestGap: ids.some((id, i) => i > 0 && blockOf(id) !== block && blockOf(ids[i - 1]) === block)
    ? Style.space(6) : 0
  readonly property real contentBudget: stripBudget - stripPadding - guestGap
  readonly property int cellBudget: Math.floor(contentBudget / Math.max(ids.length, 1))
  readonly property int gap: Math.max(0,Math.min(cellBudget - Style.space(20),Style.space(opts.style === "connected" ? 0 : opts.style === "compact" ? Math.min(2,opts.gap) : opts.gap)))
  readonly property int numberSize: Util.clamp(cellBudget - gap, Style.space(16), Style.space((opts.style === "compact" ? 12 : 16) + opts.padding * 2))
  readonly property var capacities: {
    const room = contentBudget - ids.length * numberSize - Math.max(0, ids.length - 1) * gap
    const counts = ids.map(() => 0)
    for (const child of grid.children) {
      if (!(child instanceof Local.Capsule)) continue
      const i = ids.indexOf(child.modelData)
      if (i >= 0) counts[i] = child.tileApps.length
    }
    const budget = Math.floor(room / pitch)
    const cap = maxIcons + (opts.overflow ? 1 : 0)
    if (opts.fixedWidth) return counts.map(() => Math.max(0,Math.min(cap,Math.floor(budget / counts.length),Math.max(...counts))))
    return Apps.slots(counts.map(n=>Math.min(n,cap)), budget, maxIcons, ids.indexOf(activeWorkspaceId()))
  }

  Local.ThemePalette { id: palette; options: root.opts }
  readonly property alias colors: palette
  readonly property color emptyInk: palette.empty || (root.bar ? root.bar.barForeground : palette.ink)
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

  // movewindowv2 carries address, numeric ID and name. The previous visual
  // model survives until the next event-loop turn, even on a dynamic desk.
  property var transfer: null
  function moved(data) {
    if (dragWindow) return
    const [raw,id]=data.split(",",2)
    const addr=Apps.addressOf({address:raw}), to=Number(id)
    if (!addr || !Number.isInteger(to) || to<=0 || blockOf(to)!==block) return
    // A very fast drop can be acknowledged before the first painted frame.
    // Deduplicate by client, not by whether its fade-in is already visible.
    if (preview.destination?.workspaceId===to && preview.address===addr) return
    for (let i=0;i<workspaces.count;i++) {
      const source=workspaces.itemAt(i)
      if (!source || source.workspaceId===to) continue
      const app=source.previousApps.find(a=>a.windows.some(w=>Apps.addressOf(w)===addr))
      if (!app || hiddenApp(app.id)) continue
      const win=app.windows.find(w=>Apps.addressOf(w)===addr)
      const origin=source.iconCenter(app.key,true)
      if (origin<0) return
      transferDelay.stop()
      transfer={win,to,origin,app:{id:app.id,key:app.key,icon:app.icon,name:app.name}}
      Qt.callLater(completeTransfer)
      return
    }
  }
  // The new workspace may be published after the raw event. Give the
  // compositor one bounded grace period, then drop unconfirmed animations.
  Timer { id: transferDelay; interval: 52; onTriggered: root.completeTransfer(true) }
  function completeTransfer(last=false) {
    const job=transfer
    transfer=null
    if (!job?.win || !available || !opts.dragPreview || opts.motion!=="flow" || hiddenApp(job.app.id)) return
    const dest=deskFor(job.to)
    if (job.win.workspace?.id===job.to && dest?.workspaceId===job.to && dest.tileApps.some(a=>a.windows.includes(job.win)))
      preview.fly(job.app,job.origin,dest,Apps.addressOf(job.win))
    else if (!last) { transfer=job; transferDelay.restart() }
  }

  function moveWindow(win, target) {
    const addr = Apps.addressOf(win)
    if (!addr || !Hyprland.toplevels.values.includes(win) || !ids.includes(target)
        || !win.workspace || win.workspace.id === target) return
    close()
    const source = deskFor(win.workspace.id)
    const destination = deskFor(target)
    if (source && source.modelData === win.workspace.id && destination && destination.modelData === target) {
      const app = source.tileApps.find(a => a.windows.includes(win))
      if (app && opts.dragPreview) preview.land(app, source, destination, win)
    }
    dispatch('hl.dsp.window.move({ workspace = "' + target + '", follow = false, window = "' + addr + '" })')
  }

  property real windowWheel: 0
  function cycleWindow(delta) {
    const step = Util.wheelSteps(windowWheel, delta)
    windowWheel = step.remainder
    if (!step.steps) return
    const item = deskFor(activeWorkspaceId())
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
  onAvailableChanged: if (!available) { transfer=null; close(); pointer.resetPress(); hovered = null }
  function close() {
    enterDelay.stop()
    leaveDelay.stop()
    menuRequested = false
    if (!menu || !menu.visible) menuTarget = null
  }
  function showMenu(item) {
    enterDelay.stop()
    leaveDelay.stop()
    if (editing || opts.privacy==="full" || !available || !item || !item.occupied || dragWindow || !ids.includes(item.modelData)) {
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
      if (pointer.pressed || dragWindow || !available || pointer.reflowing) return
      if (menuRequested && menuTarget === hovered) return
      if (!hovered.occupied || !opts.hoverMenu) close()
      else if (menu?.visible || menuRequested) showMenu(hovered)
      else enterDelay.restart()
    } else if (menuRequested) leaveDelay.restart()
  }
  Timer { id: enterDelay; interval: root.opts.enterDelay; onTriggered: root.showMenu(root.hovered) }
  Timer {
    id: leaveDelay
    interval: root.opts.leaveDelay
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
  readonly property alias ribbon: highlight
  Rectangle {
    visible: root.opts.style === "connected"
    anchors.fill: grid
    anchors.margins: root.inset
    radius: Style.space(10) * root.opts.radius / 100
    color: Util.alpha(palette.surface,root.opts.opacity/100)
  }
  Local.FlowHighlight { id: highlight; host: root; grid: grid; delegates: workspaces }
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
    // A neighbouring desk sliding under a stationary cursor after a drop
    // should update the highlight without opening its window card.
    property bool reflowing: false
    function retarget() {
      reflowing = !!preview.destination
      root.hovered = containsMouse || pressed ? at(mouseX, mouseY) : null
      reflowing = false
    }
    onEntered: root.hovered = at(mouseX, mouseY)
    onExited: root.hovered = null
    onPositionChanged: mouse => {
      root.hovered = at(mouse.x, mouse.y)
      if (valid && !canceledDrag && !dragging && Math.hypot(mouse.x - start.x, mouse.y - start.y) > Style.space(root.opts.threshold)) {
        dragging = true
        root.close()
      }
      if (dragging) preview.track(mouse.x,mouse.y)
    }
    onPressed: mouse => {
      root.close()
      resetPress()
      start = Qt.point(mouse.x, mouse.y)
      pressedItem = at(mouse.x, mouse.y)
      if (mouse.button===Qt.RightButton && (mouse.modifiers&Qt.AltModifier) && pressedItem) {
        const id=pressedItem.modelData
        resetPress()
        root.tool("actions",id)
        return
      }
      if (mouse.button === Qt.RightButton && (mouse.modifiers & Qt.ShiftModifier) && pressedItem?.overNumber(pointer,mouse.x,mouse.y)) {
        resetPress()
        root.openSettings()
        return
      }
      const app = mouse.button === Qt.RightButton && pressedItem && root.opts.dragWindows
        ? pressedItem.appAt(pointer, mouse.x, mouse.y) : null
      if (app) {
        const current = root.currentWindow()
        candidate = app.windows.includes(current) ? current : app.windows[0]
        transferDelay.stop()
        root.transfer=null
        preview.prepare(app,pressedItem.iconCenter(app.key),mouse.x,mouse.y)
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
      if (item && root.dragWindow && mouse.button === Qt.RightButton) {
        preview.track(mouse.x,mouse.y)
        root.moveWindow(root.dragWindow, item.modelData)
      }
      else if (item && item === pressedItem) {
        if (mouse.button === Qt.MiddleButton && root.opts.middleMove && item.overNumber(pointer, mouse.x, mouse.y))
          root.moveWindow(root.currentWindow(), item.modelData)
        else if (mouse.button === Qt.RightButton) {
          if (root.opts.rightClick === "menu") root.showMenu(item)
          else if (root.opts.rightClick === "settings") root.openSettings()
          else if (root.opts.rightClick!=="none") root.tool(root.opts.rightClick,root.opts.rightClick==="actions"?item.modelData:0)
        }
      }
      resetPress()
    }
    onWheel: wheel => {
      root.close()
      const delta = (wheel.angleDelta.y || wheel.angleDelta.x) * root.opts.sensitivity / 100 * (root.opts.invert ? -1 : 1)
      if ((wheel.modifiers & Qt.ShiftModifier) && root.opts.shiftWheel) root.cycleWindow(delta)
      else if (root.opts.scroll) root.scrollWorkspaces(delta)
    }
  }

  // Keep the drag preview inside the bar surface. It never grabs input.
  Local.DragPreview {
    id: preview
    host: root
    pointerArea: pointer
  }
}
