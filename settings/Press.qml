import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  id: button
  property string text: ""
  property string hint: text
  property bool selected: false
  property bool subtle: false
  property bool alignLeft: false
  property color ink: Commons.Color.popups.text
  property color accent: Commons.Color.accent
  readonly property bool hovered: hit.containsMouse
  function tip(open) {
    if (!hint || (hint===text && !label.truncated)) return
    let item=parent
    while (item && !item.hintController) item=item.parent
    if (!item) return
    if (open) item.hintController.show(button,hint)
    else item.hintController.hide(button)
  }
  onHoveredChanged: tip(hovered)
  onActiveFocusChanged: {
    if (activeFocus) {
      let item=parent
      while (item && !(item instanceof Flickable)) item=item.parent
      if (item) {
        const top=mapToItem(item.contentItem,0,0).y
        if (top<item.contentY) item.contentY=top
        else if (top+height>item.contentY+item.height) item.contentY=top+height-item.height
      }
    }
    tip(activeFocus)
  }
  signal clicked()
  signal reset()
  implicitHeight: Style.space(32)
  implicitWidth: Math.max(implicitHeight,label.implicitWidth+Style.space(20))
  radius: Style.space(7)
  color: Util.alpha(selected ? accent : ink,hit.pressed ? 0.23 : selected ? 0.16 : hovered || activeFocus ? 0.105 : subtle ? 0 : 0.055)
  border.color: activeFocus ? accent : "transparent"
  opacity: enabled ? 1 : 0.4
  activeFocusOnTab: enabled
  Accessible.role: Accessible.Button
  Accessible.name: hint
  Accessible.onPressAction: clicked()
  Keys.onReturnPressed: clicked()
  Keys.onEnterPressed: clicked()
  Keys.onSpacePressed: clicked()
  Behavior on color { ColorAnimation { duration: Style.duration(105); easing.type: Easing.OutCubic } }
  Caption {
    id: label
    anchors.fill: parent
    anchors.leftMargin: Style.space(8); anchors.rightMargin: Style.space(8)
    text: button.text
    font.bold: button.selected
    horizontalAlignment: button.alignLeft ? Text.AlignLeft : Text.AlignHCenter
    color: button.selected ? button.accent : button.ink
  }
  MouseArea {
    id: hit
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: m => { button.tip(false); if (m.button === Qt.RightButton) button.reset(); else button.clicked() }
  }
}
