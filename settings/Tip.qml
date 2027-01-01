import QtQuick
import qs.Commons
import qs.Commons as Commons
import "." as Local

Rectangle {
  id: tip
  required property var panel
  property Item sourceItem: null
  property string title: ""
  property string info: ""
  property string extra: ""
  property bool shown: false
  function hide(item) {
    if (item && item!==sourceItem) return
    delay.stop()
    shown=false
    sourceItem=null
    panel.highlight=""
  }
  function show(item,label,body,more,key) {
    hide()
    if (panel.opts.hints==="off" || !item || !label) return
    sourceItem=item
    title=label
    info=body || ""
    extra=panel.opts.hints==="full" ? more || "" : ""
    panel.highlight=key || ""
    delay.restart()
  }
  Timer {
    id: delay
    interval: 500
    onTriggered: {
      const item=tip.sourceItem
      if (!item || !item.visible || !item.enabled) return
      const p=item.mapToItem(tip.parent,0,0)
      const right=p.x+item.width+8, below=p.y+item.height+6
      tip.x=Util.clamp(right+tip.width<tip.parent.width-8?right:p.x,8,tip.parent.width-tip.width-8)
      tip.y=Util.clamp(right+tip.width<tip.parent.width-8?p.y:below+tip.height<tip.parent.height?below:p.y-tip.height-6,8,tip.parent.height-tip.height-8)
      tip.shown=true
    }
  }
  Connections {
    target: tip.sourceItem
    function onEnabledChanged() { if (!tip.sourceItem?.enabled) tip.hide() }
    function onVisibleChanged() { if (!tip.sourceItem?.visible) tip.hide() }
  }
  onSourceItemChanged: if (!sourceItem) shown=false
  width: Math.min(parent.width-16,Style.space(info?304:232),Math.max(titleLabel.implicitWidth+28,info?Style.space(304):0))
  height: content.height+Style.space(20)
  radius: Style.space(9)
  color: Util.mix(panel.paper,panel.ink,0.07)
  border.color: Util.alpha(panel.accent,0.55)
  opacity: shown?1:0
  visible: opacity>0
  enabled: false
  Behavior on opacity { NumberAnimation { duration: Style.duration(tip.shown?130:80); easing.type: Easing.OutCubic } }
  Column {
    id: content
    x: Style.space(12); y: Style.space(10); width: parent.width-2*x; spacing: Style.space(6)
    Local.Caption { id: titleLabel; text: tip.title; font.bold: true; color: tip.panel.accent; width: parent.width; wrapMode: Text.Wrap }
    Local.Caption { visible: !!text; text: tip.info; width: parent.width; wrapMode: Text.Wrap; lineHeight: 1.15 }
    Local.Caption { visible: !!text; text: tip.extra; width: parent.width; wrapMode: Text.Wrap; opacity: 0.77; font.pixelSize: Style.font.bodySmall }
  }
}
