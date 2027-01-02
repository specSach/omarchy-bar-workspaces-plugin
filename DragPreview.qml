import QtQuick
import qs.Commons
import "." as Local
import "WorkspaceModel.js" as Apps

Rectangle {
  id: preview
  required property var host
  required property MouseArea pointerArea
  property string iconUrl: ""
  property string letter: ""
  property string key: ""
  property string appId: ""
  property string address: ""
  property Item destination: null
  property var waitingFor: null
  property real grabOffset: 0
  property real cursor: 0
  property real start: 0
  property real end: 0
  property real leg: 0
  property real progress: 0
  property real arcHeight: 0
  readonly property bool vertical: host.vertical
  readonly property bool flow: host.opts.motion==="flow"
  readonly property bool blocked: !host.opts.dragPreview || !host.available || host.hiddenApp(appId)
  readonly property real lift: flow && destination ? 4*progress*(1-progress)*arcHeight : 0
  readonly property real cross: (host.barSize-width)/2-lift
  readonly property real handoff: progress>=1 ? 1 : Math.max(0,(progress-0.93)/0.07)
  onBlockedChanged: if (blocked) cancel()
  onDestinationChanged: if (!destination && (flight.running || timeout.running)) cancel()
  onVerticalChanged: if (destination) cancel()
  function cancel() {
    timeout.stop()
    flight.stop()
    waitingFor=null
    destination=null
    progress=1
  }
  readonly property bool dragging: host.opts.dragPreview && !!host.dragWindow && pointerArea.containsMouse
  readonly property real position: destination ? start + (progress-leg)/(1-leg) * (end-start) : cursor

  // Keep the original contact point. A mouse event maps directly to one
  // position, without a trailing animation or a jump at the drag threshold.
  function track(x,y) {
    cursor = Util.clamp((vertical ? y : x) + grabOffset - width/2, 0,
      Math.max(0,(vertical ? parent.height : parent.width) - width))
  }
  function prepare(app,center=0,x=0,y=0) {
    cancel()
    grabOffset = center - (vertical ? y : x)
    track(x,y)
    progress = 0
    appId = app.id
    iconUrl = host.iconFor(app)
    letter = app.name.charAt(0).toUpperCase()
    key = app.key
  }
  function land(app, source, target, win) {
    if (!source || !target || !flight.duration || host.hiddenApp(app.id)) return
    if (!dragging) prepare(app)
    else key = app.key
    address = Apps.addressOf(win)
    begin(dragging ? cursor : source.iconCenter(key) - width/2, target, win)
  }
  function fly(app,origin,target,addr="") {
    if (!target || !flight.duration || dragging || host.hiddenApp(app.id)) return
    const from = destination && key===app.key ? position : origin-width/2
    prepare(app)
    address = addr
    begin(from,target,null)
  }
  function begin(from,target,win) {
    start = end = cursor = from
    leg = progress = 0
    arcHeight = 0
    waitingFor = win
    destination = target
    timeout.restart()
    Qt.callLater(settle)
  }
  // Hyprland publishes the move asynchronously. Hold the drop point until
  // the receiving model confirms it, rather than flying to a guessed center.
  Timer {
    id: timeout
    interval: 150
    onTriggered: {
      preview.waitingFor = null
      preview.destination = null
    }
  }
  function settle() {
    if (!destination || blocked) return
    if (!host.ids.includes(destination.workspaceId)) { cancel(); return }
    if (waitingFor && !destination.tileApps.some(a=>a.windows.includes(waitingFor))) return
    const strip = host.ribbon
    let offset = 0
    for (let i=0; i<strip.delegates.count; i++) {
      const desk = strip.delegates.itemAt(i)
      if (!desk || !host.ids.includes(desk.workspaceId)) continue
      const span = desk.settledSpan(key)
      if (desk === destination) {
        const goal = offset + span.center - width/2
        if (flight.running && (goal===end || progress>=1)) return
        // A late sort or topology change starts a new segment at the
        // rendered pixel, without resetting the arc or the handoff clock.
        const here = position
        leg = progress
        start = here
        end = goal
        waitingFor = null
        timeout.stop()
        if (!flight.running) {
          arcHeight = Math.min(3,Math.abs(end-start)/12,Math.max(0,(host.barSize-host.iconSize)/2-1))
          flight.start()
        }
        return
      }
      offset += span.size + strip.grid.spacing
    }
  }
  NumberAnimation {
    id: flight
    target: preview
    property: "progress"
    to: 1
    duration: preview.host.duration(200,"moveMs")
    onDurationChanged: if (!duration && preview.destination) preview.cancel()
    easing.type: Easing.Bezier
    easing.bezierCurve: [0.22,0.35,0.32,1,1,1]
    onFinished: preview.destination = null
  }
  property real presence: (dragging || destination) && !blocked ? 1 : 0
  Behavior on presence { NumberAnimation { duration: preview.host.duration(90,"hoverMs"); easing.type: Easing.OutCubic } }
  opacity: presence * (1-handoff)
  visible: !blocked && opacity > 0
  width: host.iconSize + Style.space(flow?2:6)
  height: width
  radius: width / 2
  x: vertical ? cross : position
  y: vertical ? position : cross
  scale: flow?1+lift*0.035:1
  color: host.colors.paper
  border.color: flow?"transparent":host.colors.accent
  Local.AppIcon {
    id: ghost
    anchors.centerIn: parent
    width: preview.host.iconSize
    height: width
    iconUrl: preview.visible || preview.pointerArea.pressed ? preview.iconUrl : ""
    animateReplacement: false
  }
  Text {
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: preview.letter
    visible: ghost.missing
    color: preview.host.colors.surfaceInk
    font.pixelSize: Style.font.bodySmall
  }
}
