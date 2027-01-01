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
  property Item destination: null
  property real start: 0
  property real progress: 0
  readonly property bool vertical: host.vertical
  readonly property bool dragging: host.opts.dragPreview && !!host.dragWindow && pointerArea.containsMouse
  readonly property real cursor: presence > 0 ? (vertical ? pointerArea.mouseY : pointerArea.mouseX) + Style.space(7) : 0
  readonly property real end: destination ? destination.iconCenter(key) - width / 2 : start
  readonly property real position: Util.clamp(destination ? start + progress * (end - start) : cursor,
    0, (vertical ? host.height : host.width) - width)

  function prepare(app) {
    flight.stop()
    destination = null
    progress = 0
    iconUrl = host.iconFor(app)
    letter = app.name.charAt(0).toUpperCase()
    key = app.key
  }
  function land(app, source, target) {
    if (!flight.duration) return
    if (!dragging) prepare(app)
    start = dragging ? position : source.iconCenter(key) - width / 2
    progress = 0
    destination = target
    flight.restart()
  }
  NumberAnimation {
    id: flight
    target: preview
    property: "progress"
    to: 1
    duration: preview.host.duration(200,"moveMs")
    easing.type: Easing.OutCubic
    onFinished: preview.destination = null
  }
  property real presence: dragging || destination ? 1 : 0
  Behavior on presence { NumberAnimation { duration: preview.host.duration(90,"hoverMs"); easing.type: Easing.OutCubic } }
  opacity: presence * (1 - Math.pow(progress, 5))
  visible: host.available && opacity > 0
  width: host.iconSize + Style.space(6)
  height: width
  radius: width / 2
  x: vertical ? (host.width - width) / 2 : position
  y: vertical ? position : (host.height - height) / 2
  color: host.colors.paper
  border.color: host.colors.accent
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
