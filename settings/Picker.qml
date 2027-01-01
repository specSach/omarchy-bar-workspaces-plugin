import QtQuick
import qs.Commons
import "." as Local

Rectangle {
  id: picker
  required property var panel
  required property string value
  required property var action
  property string title: ""
  property string chosen: value
  property bool valid: true
  default property alias content: body.data
  color: Util.alpha(panel.paper,0.82)
  radius: Style.space(14)
  focus: true
  Component.onCompleted: forceActiveFocus()
  Keys.onEscapePressed: panel.closePicker()
  property Item layout: Item {
    parent: picker
    anchors.fill: parent
    MouseArea { anchors.fill: parent; onClicked: picker.panel.closePicker() }
    Rectangle {
      anchors.centerIn: parent
      width: Math.min(parent.width-24,Style.space(502))
      height: Math.min(parent.height-24,Style.space(524))
      radius: Style.space(12); color: picker.panel.paper; border.color: picker.panel.accent
      MouseArea { anchors.fill: parent }
      Local.Caption {
        x: Style.space(20); y: Style.space(16)
        text: picker.title; font.bold: true; color: picker.panel.accent
      }
      Item {
        id: body
        anchors.fill: parent; anchors.margins: Style.space(20)
        anchors.topMargin: Style.space(49); anchors.bottomMargin: Style.space(62)
        clip: true
      }
      Row {
        anchors.right: body.right; anchors.bottom: parent.bottom; anchors.bottomMargin: Style.space(15)
        spacing: Style.space(6)
        Local.Press { text: picker.panel.t("Авто","Auto"); onClicked: if (picker.action("")!==false) picker.panel.closePicker() }
        Local.Press { text: picker.panel.t("Отмена","Cancel"); onClicked: picker.panel.closePicker() }
        Local.Press {
          text: picker.panel.t("Применить","Apply"); selected: true; enabled: picker.valid
          onClicked: if (picker.action(picker.chosen)!==false) picker.panel.closePicker()
        }
      }
    }
  }
}
