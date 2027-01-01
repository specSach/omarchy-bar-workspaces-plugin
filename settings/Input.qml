import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  id: field
  property string placeholder: ""
  property alias text: input.text
  property alias editor: input
  signal accepted()
  color: Util.alpha(Commons.Color.popups.text,0.055)
  border.color: input.activeFocus ? Commons.Color.accent : "transparent"
  radius: Style.space(7)
  implicitHeight: Style.space(34)
  Caption {
    anchors.fill: parent
    anchors.leftMargin: Style.space(11)
    visible: !field.text
    opacity: 0.6
    text: field.placeholder
  }
  TextInput {
    id: input
    anchors.fill: parent
    anchors.leftMargin: Style.space(11); anchors.rightMargin: Style.space(8)
    clip: true
    verticalAlignment: TextInput.AlignVCenter
    font.family: Style.font.family; font.pixelSize: Style.font.body
    color: Commons.Color.popups.text
    selectionColor: Commons.Color.accent
    selectedTextColor: Commons.Color.popups.background
    maximumLength: 128
    activeFocusOnTab: true
    selectByMouse: true
    Accessible.name: field.placeholder
    onAccepted: field.accepted()
  }
}
