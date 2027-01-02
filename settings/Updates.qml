import QtQuick
import Quickshell.Io
import qs.Commons as Commons

Item {
  id: news
  required property var panel
  readonly property string repo: "https://github.com/specSach/omarchy-bar-workspaces-plugin"
  readonly property string marketplace: "https://plugins.omarchy.org/plugin.html?id=bar.workspaces_nt"
  readonly property string helper: decodeURIComponent(Qt.resolvedUrl("../helpers/release.py").toString().replace(/^file:\/\//,""))
  readonly property string statePath: Commons.Color.stateHome+"/omarchy/bar.workspaces_nt.updates.json"
  readonly property string current: local[0].version
  readonly property var local: JSON.parse(bundled.text())
  property var remote: []
  property double checked: 0
  property double attempted: 0
  property string seen: ""
  property string ignored: ""
  property string error: ""
  readonly property bool busy: fetch.running
  readonly property var entries: remote.filter(r=>newer(r.version,current)).concat(local)
  readonly property string latest: entries[0].version
  readonly property bool available: latest!==current
  readonly property bool unread: seen!==current+":"+latest && (!available || ignored!==latest)
  FileView { id: bundled; path: Qt.resolvedUrl("../releases.json"); blockAllReads: true }
  FileView {
    id: cache
    path: news.statePath; blockAllReads: true; atomicWrites: true; printErrors: false
    onSaveFailed: news.error="cache"
  }
  function newer(a,b) {
    const x=a.split(".").map(Number), y=b.split(".").map(Number)
    for (let i=0;i<3;i++) if (x[i]!==y[i]) return x[i]>y[i]
    return false
  }
  function valid(list) {
    return Array.isArray(list) && list.length<=24 && list.every((r,i)=>
      typeof r?.version==="string" && /^(?:0|[1-9]\d{0,5})(?:\.(?:0|[1-9]\d{0,5})){2}$/.test(r.version) &&
      Object.keys(r).length===3 &&
      (!i || newer(list[i-1].version,r.version)) && [r.ru,r.en].every(lines=>
        Array.isArray(lines) && lines.length>0 && lines.length<=12 &&
        lines.every(s=>typeof s==="string" && s.length>0 && s.length<=512 && !/[\x00-\x1f\x7f-\x9f]/.test(s))))
  }
  function save() { cache.setText(JSON.stringify({seen,ignored,attempted,checked,remote})) }
  function read() { seen=current+":"+latest; save() }
  function skip() { ignored=latest; read() }
  function check() {
    if (busy) return
    error=""
    attempted=Date.now()
    save()
    fetch.running=true
  }
  Component.onCompleted: {
    try {
      const text=cache.text()
      if (text && text.length<=180000) {
        const x=JSON.parse(text)
        if (valid(x.remote)) remote=x.remote
        if (Number.isSafeInteger(x.checked) && x.checked>0 && x.checked<=Date.now()) checked=x.checked
        if (Number.isSafeInteger(x.attempted) && x.attempted>0 && x.attempted<=Date.now()) attempted=x.attempted
        if (typeof x.seen==="string" && x.seen.length<=48) seen=x.seen
        if (typeof x.ignored==="string" && x.ignored.length<=20) ignored=x.ignored
      }
    } catch (_) { error="cache" }
    if (Date.now()-attempted>=86400000) Qt.callLater(checkOnOpen)
  }
  function checkOnOpen() { if (panel.opts.autoCheck && !panel.closing) check() }
  Process {
    id: fetch
    command: ["timeout","16","python3","-I",news.helper,"check"]
    stdout: StdioCollector { id: result }
    onExited: code=>{
      try {
        const x=JSON.parse(result.text)
        if (code!==0 || !news.valid(x) || !x.length) throw Error()
        news.remote=x
        news.checked=Date.now()
        news.save()
      } catch (_) { news.error="offline" }
    }
  }
}
