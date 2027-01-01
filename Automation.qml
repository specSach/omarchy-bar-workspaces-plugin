import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "WorkspaceModel.js" as Apps
import "settings/Catalog.js" as C

// Created only for configured conditions, placement rules or an explicit launch.
// The first live bar routes new clients. Each display resolves its own profile.
Item {
  id: engine
  readonly property var host: parent.controller
  readonly property var conditions: host.config.automatic
  readonly property var triggers: Object.keys(conditions).filter(k=>k.startsWith("app:"))
  readonly property bool watch: host.leader && host.routing
  property bool ready: false
  property var known: new Set()
  property var pending: []
  function appId(w) { return w?.wayland?.appId || w?.lastIpcObject?.class || "" }
  function same(w,id) {
    const app=appId(w)
    return app && (app===id || host.entryFor(app)?.id===id)
  }
  readonly property string activeName: {
    const keys=conditions
    for (const key of triggers) {
      if (host.liveWindows().some(w=>appId(w)===key.slice(4))) return keys[key]
    }
    if (keys.fullscreen && (host.underFullscreen || host.currentWindow()?.wayland?.fullscreen)) return keys.fullscreen
    if (keys.saver && PowerProfiles.profile===PowerProfile.PowerSaver) return keys.saver
    if (keys.external || keys.internal) {
      const external=Quickshell.screens.some(s=>! /^(eDP|LVDS|DSI)/i.test(s.name))
      if (external && keys.external) return keys.external
      if (!external && keys.internal) return keys.internal
    }
    return (keys.ac || keys.battery) ? (UPower.onBattery?keys.battery:keys.ac)||"" : ""
  }
  readonly property string revision: watch || pending.length ? host.liveWindows().map(w=>
    Apps.addressOf(w)+":"+appId(w)+":"+(w.workspace?.id||0)).join("|"):""
  onRevisionChanged: if (ready && !settle.running) settle.start()
  onWatchChanged: if (ready && watch && !pending.length) known=new Set(host.liveWindows())
  Component.onCompleted: {
    known=new Set(host.liveWindows())
    ready=true
  }
  Timer { id: settle; interval: 110; onTriggered: engine.process() }
  Timer {
    id: expiry
    onTriggered: engine.queue(engine.pending.filter(p=>p.until>Date.now()))
  }
  function queue(jobs) {
    pending=jobs
    expiry.stop()
    if (jobs.length) {
      expiry.interval=Math.max(1,jobs[0].until-Date.now())
      expiry.start()
    } else release()
  }
  Connections {
    target: engine.host
    function onLockedChanged() {
      if (engine.host.locked) engine.queue([])
      engine.known=new Set(engine.host.liveWindows())
    }
  }
  function release() { if (!pending.length) Qt.callLater(unload) }
  function unload() { if (!pending.length) host.runningTool=false }
  function target(slot,screen) {
    return host.screenTargets().find(d=>d.slot===slot && d.screen===screen)?.id||0
  }
  function process() {
    const live=host.liveWindows()
    const next=new Set()
    const waiting=pending.filter(p=>p.until>Date.now())
    for (const w of live) {
      // Hyprland may temporarily clear workspace / appId on a known client.
      if (known.has(w)) { next.add(w); continue }
      const app=appId(w)
      if (!w || !app || !w.workspace || !Apps.addressOf(w)) continue
      next.add(w)
      if (w.wayland?.parent || host.locked || w.workspace.id<=0) continue
      const i=waiting.findIndex(p=>same(w,p.id))
      if (i>=0) {
        const job=waiting.splice(i,1)[0]
        if (target(job.slot,job.screen)===job.to)
          host.movePlan([{win:w,from:w.workspace.id,to:job.to}],false,false,true)
        continue
      }
      if (!watch) continue
      const rule=host.config.rules[app]
      if (!rule?.slot || (rule.except && String(w.title||"").toLowerCase().includes(rule.except.toLowerCase()))) continue
      const to=target(rule.slot,rule.screen||w.workspace.monitor?.name||w.monitor?.name||host.monitorName)
      if (to) host.movePlan([{win:w,from:w.workspace.id,to}],false,!!rule.follow,true)
    }
    known=next
    if (waiting.length!==pending.length) queue(waiting)
    release()
  }
  function builtin(name) {
    const item=C.presets.find(p=>p[0]===name)
    if (item) host.temporary(name,item[3])
    release()
  }
  function launch(id,to) {
    const app=host.desktop(id)
    const dest=host.screenTargets().find(d=>d.id===to)
    if (host.locked || !app || !dest || pending.some(p=>p.id===id)) {
      release()
      return false
    }
    const current=host.liveWindows().find(w=>same(w,id) && w.workspace?.id===to)
    if (current) { host.activate(current); release(); return true }
    if (!pending.length && !watch) known=new Set(host.liveWindows())
    queue(pending.concat([{id,to,screen:dest.screen,slot:dest.slot,until:Date.now()+15000}]))
    app.execute()
    return true
  }
  function run(name) {
    const flow=host.config.flows[name]
    if (!flow || host.locked) { release(); return }
    const plan=[]
    const start=[]
    for (const job of flow.apps) {
      const to=target(job.slot,job.screen || host.monitorName)
      if (!to) continue
      const clients=host.liveWindows().filter(w=>same(w,job.id) && !w.wayland?.parent && w.workspace?.id>0)
      if (!clients.length) start.push({id:job.id,to})
      else if (!clients.some(w=>w.workspace.id===to)) plan.push({win:clients[0],from:clients[0].workspace.id,to})
    }
    if (flow.profile) host.temporary(flow.profile,host.config.presets[flow.profile])
    if (plan.length) host.movePlan(plan,false,false)
    for (const job of start) host.launchHere(job.id,job.to)
    release()
  }
}
