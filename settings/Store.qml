import QtQuick
import Quickshell.Io
import "../Options.js" as Options

// A QtObject avoids colliding with Item.data, its default list of children.
QtObject {
  id: store
  required property var host
  required property var archive
  property var data: host.config
  property string previous: ""
  property string error: ""
  property bool dirty: false
  property bool writing: false
  property bool saving: dirty || writing
  property var undo: []
  property var redo: []
  property var start: null
  property string notice: ""
  property bool initialized: false
  property var beforeSave: null
  Component.onCompleted: {
    data = host.config
    previous = host.diskText
    if (!host.parsed) error = "JSON"
    initialized = true
  }
  function begin() { if (!start) start = data }
  function finish() {
    if (!start) return
    if (start !== data) remember(start)
    start = null
    if (dirty) delay.restart()
  }
  function remember(old) { undo = undo.slice(-29).concat([old]); redo = [] }
  function patch(changes) { return apply(Object.assign({},data,changes)) }
  function favorite(group,value,offset) {
    const items=data[group].slice()
    const i=items.indexOf(value)
    if (i<0) items.push(value)
    else {
      items.splice(i,1)
      if (offset) items.splice(Math.max(0,i+offset),0,value)
    }
    const change={}
    change[group]=items
    return patch(change)
  }
  function apply(next,restoring) {
    if (error || !Options.parse(JSON.stringify(next,null,2)+"\n")) return false
    if (JSON.stringify(data) === JSON.stringify(next)) return true
    if (!restoring && !start) remember(data)
    data = next
    notice = ""
    dirty = true
    if (!start) delay.restart()
    return true
  }
  function change(key,value) {
    if (value!==undefined && !Options.valid(key,value)) return
    const values = Object.assign({},data.values)
    if (value === undefined) delete values[key]
    else values[key] = value
    const next=Object.assign({},data,{values})
    // Drag frames only change one bounded scalar. Validate the entire document
    // at commit time, never serialize all saved profiles for each pointer event.
    if (start && !error) {
      data=next
      dirty=true
      return
    }
    return apply(next)
  }
  function history(forward) {
    finish()
    const stack = forward ? redo : undo
    const old = data
    if (!stack.length || !apply(stack[stack.length-1],true)) return
    if (forward) { redo = redo.slice(0,-1); undo = undo.concat([old]) }
    else { undo = undo.slice(0,-1); redo = redo.concat([old]) }
  }
  function flush() {
    finish()
    delay.stop()
    if (!initialized || !dirty || error || writing) return
    writer.reload()
    const text = JSON.stringify(data,null,2)+"\n"
    if (!Options.parse(text)) { error="JSON"; return }
    if (writer.text() !== previous && writer.text() !== text) { error = "JSON: external edit"; return }
    dirty = false
    if (writer.text() === text) return
    beforeSave=Options.parse(previous)
    previous = text
    writing = true
    writer.setText(text)
  }
  function reload() {
    if (writing) return
    delay.stop()
    host.reread()
    if (!host.parsed) { error = "JSON"; return }
    previous = host.diskText
    data = host.config
    error = ""; dirty = false; undo = []; redo = []
  }
  readonly property Timer delay: Timer { interval: 220; onTriggered: if (!store.start) store.flush() }
  readonly property FileView writer: FileView {
    path: store.host.configPath
    atomicWrites: true
    blockAllReads: true
    printErrors: false
    onSaved: {
      if (store.beforeSave) store.archive.save(store.beforeSave,false)
      store.beforeSave=null
      store.writing = false
      store.host.reread()
      if (store.dirty && !store.start) store.flush()
    }
    onSaveFailed: { store.writing = false; store.error = "I/O" }
  }
  function preset(name,values,oldName) {
    name = name.trim()
    if (!Options.name(name) || (data.presets[name] && name !== oldName && values)) return false
    const presets = Object.assign({},data.presets)
    const screens = Object.assign({},data.screens)
    const automatic=Object.assign({},data.automatic)
    const flows=Object.assign({},data.flows)
    if (oldName) {
      delete presets[oldName]
      for (const id in screens) if (screens[id] === oldName) {
        if (values) screens[id] = name
        else delete screens[id]
      }
      for (const key in automatic) if (automatic[key]===oldName) {
        if (values) automatic[key]=name
        else delete automatic[key]
      }
      for (const key in flows) if (flows[key].profile===oldName)
        flows[key]=Object.assign({},flows[key],{profile:values?name:""})
    }
    if (values) presets[name] = values
    return apply(Object.assign({},data,{screens,presets,automatic,flows}))
  }
  function entry(group,id,value) {
    if (!Options.name(id)) return false
    const bag = Object.assign({},data[group])
    if (value) bag[id] = value
    else delete bag[id]
    const next = Object.assign({},data)
    next[group] = bag
    return apply(next)
  }
  function exportFile(values) {
    const text = JSON.stringify({schema:1,values},null,2)+"\n"
    transfer.reload()
    if (transfer.text() === text) notice = "export"
    else transfer.setText(text)
  }
  function importFile() {
    transfer.reload()
    try {
      const raw = transfer.text()
      if (raw.length < 32768) {
        const x = JSON.parse(raw)
        if (x.schema === 1 && Options.validOptions(x.values) && Object.keys(x.values).length) return x.values
      }
    } catch (_) {}
    notice = "invalid"
    return null
  }
  readonly property FileView transfer: FileView {
    path: store.host.configPath.replace(/\.json$/, ".preset.json")
    atomicWrites: true
    blockAllReads: true
    printErrors: false
    onSaved: store.notice = "export"
    onSaveFailed: store.notice = "invalid"
  }
}
