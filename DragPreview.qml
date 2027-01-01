import QtQuick
import qs.Commons
import "." as Local

Rectangle {
  id: preview
  required property var host
  required property MouseArea pointerArea
  property string iconUrl: ""
  property string letter: ""
  property string key: ""
  property string appId: ""
  property Item destination: null
  property real start: 0
  property real progress: 0
  readonly property bool vertical: host.vertical
  readonly property bool flow: host.opts.motion==="flow"
  readonly property bool blocked: !host.opts.dragPreview || !host.available || host.hiddenApp(appId)
  readonly property real lift: flow && destination ? 4*progress*(1-progress)*Math.min(3,Math.max(0,(host.barSize-host.iconSize)/2-1)):0
  readonly property real cross: (host.barSize-width)/2-lift
  onBlockedChanged: if (blocked) cancel()
  onDestinationChanged: if (!destination && flight.running) cancel()
  onVerticalChanged: if (destination) cancel()
  function cancel() {
    flight.stop()
    destination=null
    progress=1
  }
  readonly property bool dragging: host.opts.dragPreview && !!host.dragWindow && pointerArea.containsMouse
  readonly property real cursor: presence > 0 ? (vertical ? pointerArea.mouseY : pointerArea.mouseX) + Style.space(7) : 0
  readonly property real end: destination ? destination.iconCenter(key) - width / 2 : start
  readonly property real position: Util.clamp(destination ? start + progress * (end - start) : cursor,
    0, Math.max(0,(vertical ? parent.height : parent.width) - width))

  function prepare(app) {
    flight.stop()
    destination = null
    progress = 0
    appId = app.id
    iconUrl = host.iconFor(app)
    letter = app.name.charAt(0).toUpperCase()
    key = app.key
  }
  function land(app, source, target) {
    if (!source || !target || !flight.duration || host.hiddenApp(app.id)) return
    if (!dragging) prepare(app)
    start = dragging ? position : source.iconCenter(key) - width / 2
    progress = 0
    destination = target
    flight.restart()
  }
  function fly(app,origin,target) {
    if (!flow || !target || !flight.duration || dragging || host.hiddenApp(app.id)) return
    prepare(app)
    start=origin-width/2
    destination=target
    flight.restart()
  }
  NumberAnimation {
    id: flight
    target: preview
    property: "progress"
    to: 1
    duration: preview.host.duration(200,"moveMs")
    onDurationChanged: if (!duration && running) preview.cancel()
    easing.type: Easing.Bezier
    easing.bezierCurve: [0.27,0.12,0.24,1,1,1]
    onFinished: preview.destination = null
  }
  property real presence: dragging || destination ? 1 : 0
  Behavior on presence { NumberAnimation { duration: preview.host.duration(90,"hoverMs"); easing.type: Easing.OutCubic } }
  opacity: presence * (flow?Math.min(1,(1-progress)*5):(1 - Math.pow(progress, 5)))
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
