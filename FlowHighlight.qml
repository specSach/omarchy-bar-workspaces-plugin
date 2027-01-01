import QtQuick
import qs.Commons

// One moving surface per strip. The hit targets remain fixed. Interpolate
// against live geometry so an incoming icon can change the destination width.
Item {
  id: ribbon
  required property var host
  required property var delegates
  required property var grid
  x: grid.x; y: grid.y; width: grid.width; height: grid.height; scale: grid.scale
  readonly property bool vertical: host.vertical
  readonly property bool enabledFlow: host.opts.motion==="flow" && host.duration(180,"switchMs")>0
  readonly property int selected: host.activeWorkspaceId()
  property Item target: null
  property real fromPos: 0
  property real fromSize: 0
  property real progress: 1
  readonly property real goal: target?(vertical?target.y:target.x)+target.before:0
  readonly property real size: target?target.length-target.before:0
  readonly property real stretch: Math.min(Math.abs(goal-fromPos)*0.16,Style.space(10))*4*progress*(1-progress)
  readonly property real position: fromPos+(goal-fromPos)*progress-stretch/2
  readonly property real extent: fromSize+(size-fromSize)*progress+stretch
  readonly property bool moving: travel.running && !!target
  visible: moving
  function align() {
    let dest=null
    for (let i=0;i<delegates.count;i++) {
      const item=delegates.itemAt(i)
      if (item?.workspaceId===selected) { dest=item; break }
    }
    if (dest===target) return
    const start=position, length=extent
    const animate=enabledFlow && target && dest && target.parent && length>0 && target.workspaceId!==dest.workspaceId
    travel.stop()
    target=dest
    fromPos=start
    fromSize=length
    if (animate) travel.restart()
    else progress=1
  }
  onSelectedChanged: Qt.callLater(align)
  onEnabledFlowChanged: if (!enabledFlow) { travel.stop(); progress=1 }
  Component.onCompleted: Qt.callLater(align)
  Connections {
    target: ribbon.delegates
    function onItemAdded() { Qt.callLater(ribbon.align) }
    function onItemRemoved() { Qt.callLater(ribbon.align) }
  }
  NumberAnimation {
    id: travel; target: ribbon; property: "progress"; from: 0; to: 1
    duration: ribbon.host.duration(180,"switchMs"); easing.type: Easing.OutCubic
  }
  Rectangle {
    readonly property var opts: ribbon.host.opts
    x: ribbon.vertical?ribbon.host.inset:ribbon.position
    y: ribbon.vertical?ribbon.position:ribbon.host.inset
    width: ribbon.vertical?ribbon.host.barSize-2*x:ribbon.extent
    height: ribbon.vertical?ribbon.extent:ribbon.host.barSize-2*y
    radius: Math.min(width,height)*opts.radius/200
    color: Util.alpha(ribbon.host.colors.accent,opts.opacity/100*(opts.style==="outline"?0.15:opts.style==="soft"?0.72:1))
    border.width: opts.style==="outline"?Math.max(1,opts.border):opts.border
    border.color: ribbon.host.colors.accent
  }
}
