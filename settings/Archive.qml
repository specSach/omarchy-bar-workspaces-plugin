import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import "../Options.js" as O

Item {
  id: archive
  property var entries: []
  property var recent: []
  property int lastPage: 11
  property bool advanced: false
  property bool introduced: false
  property bool failed: false
  property double lastWrite: 0
  FileView {
    id: file
    path: Commons.Color.stateHome+"/omarchy/bar.workspaces_nt.history.json"
    blockAllReads: true
    printErrors: false
    atomicWrites: true
    onSaveFailed: archive.failed=true
  }
  Component.onCompleted: {
    try {
      const text=file.text()
      if (!text) return
      if (text.length>3000000) throw Error()
      const x=JSON.parse(text)
      entries=x.entries.slice(0,20).filter(e=>Number.isSafeInteger(e.time) && e.time>0 && e.time<=Date.now() &&
        typeof e.snapshot==="string" && O.parse(e.snapshot))
      if (Number.isInteger(x.lastPage)) lastPage=x.lastPage
      advanced=x.advanced===true
      introduced=x.introduced===true
      recent=(x.recent||[]).slice(0,8).filter(v=>v && O.valid("accent",v))
    } catch (_) { failed=true }
  }
  function persist() {
    if (!failed) file.setText(JSON.stringify({entries,lastPage,advanced,introduced,recent}))
  }
  function save(data,manual) {
    const time=Date.now()
    if (!manual && time-lastWrite<1400) return
    lastWrite=manual?0:time
    const snapshot=JSON.stringify(data)
    if (!manual && entries[0]?.snapshot===snapshot) return
    entries=[{time,manual,snapshot}].concat(entries.slice(0,19))
    persist()
  }
}
