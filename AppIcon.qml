import QtQuick
import qs.Commons

// Keep the current pixels until their replacement has decoded. A newer
// revision cancels only the pending frame, never the displayed one.
Item {
  id: icon
  required property string iconUrl
  property bool animateReplacement: true
  property int fadeTime: Style.duration(200)
  readonly property bool ready: !!front && front.status === Image.Ready
  readonly property bool themed: ready && front.source.toString().includes("?theme=")
  readonly property bool missing: !ready && (!iconUrl || failed)
  property bool failed: false
  property int retries: 0
  property Image front: null
  property Image pending: null
  property real blend: 0
  property bool started: false
  Component.onCompleted: {
    started = true
    load()
  }
  Component.onDestruction: started=false
  onIconUrlChanged: {
    retry.stop()
    retries = 0
    if (started) Qt.callLater(load)
  }

  Timer {
    id: retry
    interval: 120
    onTriggered: icon.load()
  }

  function load() {
    if (!icon || !started || !frameFactory) return
    failed = false
    const keepNewer = fade.running && blend >= 0.5
    fade.stop()
    if (keepNewer) commit()
    blend = 0
    if (pending) { pending.destroy(); pending = null }
    if (!iconUrl) { clearFront(); return }
    if (ready && front.source.toString() === iconUrl) return
    if (!animateReplacement) clearFront()
    // Set source only after assigning pending: a cached image can finish
    // synchronously. Badges and empty slots never instantiate an Image.
    // Keep revision-specific SVGs out of Qt's global image cache. Set this
    // once, so a change of pack cannot invalidate the frame still on screen.
    pending = frameFactory.createObject(icon, {cache: !iconUrl.includes("?theme=")})
    pending.source = iconUrl
  }

  function clearFront() {
    if (front) { front.destroy(); front = null }
  }

  function commit() {
    const old = front
    front = pending
    pending = null
    blend = 0
    if (old) old.destroy()
  }

  NumberAnimation {
    id: fade
    target: icon
    property: "blend"
    from: 0
    to: 1
    duration: icon.fadeTime
    easing.type: Easing.OutCubic
    onFinished: icon.commit()
  }

  Component {
    id: frameFactory
    Image {
      anchors.fill: parent
      asynchronous: true
      // Qt's SVG loader already applies the window DPR to sourceSize.
      // A 2x decode followed by mipmap filtering loses the thinnest strokes.
      sourceSize: Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
      fillMode: Image.PreserveAspectFit
      smooth: true
      mipmap: false
      z: this === icon.pending ? 1 : 0
      opacity: this === icon.front ? 1 - icon.blend * icon.blend : icon.blend
      onStatusChanged: {
        if (this !== icon.pending) return
        if (status === Image.Error) {
          if (icon.retries++ < 1) retry.restart()
          else {
            icon.failed = true
            icon.clearFront()
            icon.pending = null
            this.destroy()
          }
          return
        }
        if (status !== Image.Ready) return
        if (icon.ready && fade.duration > 0) fade.start()
        else icon.commit()
      }
    }
  }
}
