import QtQuick
import qs.Commons
import "." as Local
import "WorkspaceModel.js" as Apps

Item {
  id: map
  required property var popup
  readonly property var boxes: Apps.layout(popup.snapshot||[])
  readonly property bool hasData: boxes.length>0
  clip: true
  Repeater {
    model: map.boxes
    Rectangle {
      required property var modelData
      readonly property var app: modelData.app
      readonly property bool highlighted: map.popup.pointed===modelData.uid || (!map.popup.pointed && modelData.uid===map.popup.selected)
      x: Math.round(modelData.x*map.width)+1; y: Math.round(modelData.y*(map.height-4))+1
      width: Math.max(1,Math.round(modelData.width*map.width)-2)
      height: Math.max(1,Math.round(modelData.height*(map.height-4))-2)
      radius: Math.min(width/2,height/2,Style.space(5)); clip: true
      color: Util.mix(map.popup.colors.card,highlighted?map.popup.colors.accent:map.popup.colors.cardText,highlighted?0.24:0.07)
      border.color: highlighted?map.popup.colors.accent:map.popup.colors.cardBorder
      Local.AppIcon {
        width: Math.max(1,Math.min(parent.width-6,parent.height-6,Style.space(20))); height: width
        anchors.centerIn: parent
        iconUrl: width<9 || Apps.masked(map.popup.opts,map.popup.controller.config.rules,parent.app.id)?"":map.popup.controller.iconFor(parent.app)
      }
      MouseArea {
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onEntered: map.popup.pointed=parent.modelData.uid
        onExited: if (map.popup.pointed===parent.modelData.uid) map.popup.pointed=""
        onClicked: map.popup.choose(parent.modelData.uid)
      }
    }
  }
}
