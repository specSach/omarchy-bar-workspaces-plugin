import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../Options.js" as O

Item {
  id: row
  required property var panel
  required property var spec
  readonly property string option: spec[0]
  readonly property var limits: O.ranges[option]
  readonly property var choices: O.enums[option]
  readonly property var value: panel.opts[option]
  readonly property bool toggle: typeof value === "boolean"
  readonly property bool narrow: width < Style.space(410) && !toggle
  readonly property string unit: spec[3] === undefined ? " px" : spec[3] === "ms" ? panel.t(" мс"," ms") : spec[3]
  readonly property string title: panel.t(spec[1],spec[2])
  objectName: option
  width: parent.width
  height: Style.space(narrow ? 68 : 43)
  function set(v) { panel.prefs.change(option,v) }
  function reset() { set(undefined) }
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.RightButton | Qt.LeftButton
    onClicked: m => { if (m.button===Qt.RightButton) row.reset(); else if (row.toggle) row.set(!row.value) }
  }
  Caption {
    width: row.narrow ? parent.width : row.toggle ? parent.width-Style.space(60) : parent.width-controls.width-Style.space(10)
    height: row.narrow ? Style.space(28) : parent.height
    text: row.title
    wrapMode: Text.Wrap
    maximumLineCount: 2
  }
  Loader {
    id: controls
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: Style.space(row.narrow ? 40 : 43)
    width: row.narrow ? row.width : row.toggle ? Style.space(44) : Math.min(row.width*0.49,Style.space(264))
    sourceComponent: row.toggle ? binary : row.limits ? numeric : row.choices ? select : colorField
  }
  Component {
    id: binary
    Item {
      activeFocusOnTab: true
      Accessible.role: Accessible.CheckBox
      Accessible.name: row.title
      Accessible.checked: row.value
      Accessible.onToggleAction: row.set(!row.value)
      Keys.onSpacePressed: row.set(!row.value)
      Keys.onReturnPressed: row.set(!row.value)
      Rectangle {
        anchors.centerIn: parent
        width: Style.space(37); height: Style.space(21); radius: height/2
        color: row.value ? row.panel.accent : Util.alpha(row.panel.ink,0.2)
        border.color: parent.activeFocus ? row.panel.ink : "transparent"
        Behavior on color { ColorAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
        Rectangle {
          width: parent.height-Style.space(6); height: width; radius: width/2
          anchors.verticalCenter: parent.verticalCenter
          x: row.value ? parent.width-width-Style.space(3) : Style.space(3)
          color: row.value ? row.panel.paper : row.panel.ink
          Behavior on x { NumberAnimation { duration: Style.duration(135); easing.type: Easing.OutCubic } }
        }
      }
    }
  }
  Component {
    id: numeric
    Item {
      Ui.PanelSlider {
        id: slider
        anchors.left: parent.left; anchors.right: number.left; anchors.rightMargin: Style.space(14)
        height: parent.height
        minimum: row.limits[1]; maximum: row.limits[2]
        step: 1; integer: true; activeFocusOnTab: true
        value: row.value
        fillColor: row.panel.accent
        knobColor: activeFocus ? row.panel.ink : row.panel.accent
        trackColor: Util.alpha(row.panel.ink,0.18)
        Accessible.name: row.title
        Accessible.role: Accessible.Slider
        onDraggingChanged: if (dragging) row.panel.prefs.begin(); else row.panel.prefs.finish()
        onMoved: n => row.set(Math.round(n))
        onRightClicked: row.reset()
        Keys.onLeftPressed: row.set(Math.max(minimum,value-1))
        Keys.onRightPressed: row.set(Math.min(maximum,value+1))
      }
      Press {
        id: number
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: Style.space(76)
        text: row.value+row.unit
        onClicked: row.panel.prompt(row.title+" · "+slider.minimum+"–"+slider.maximum,String(row.value),s=>{
          const n = Number(s)
          if (!s.trim() || !O.valid(row.option,n)) return false
          row.set(n); return true
        })
        onReset: row.reset()
      }
    }
  }
  Component {
    id: select
    Item {
      Press {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        readonly property var labels: row.panel.t(row.spec[3],row.spec[4]).split("|")
        text: labels[row.choices.indexOf(row.value)]+"   󰅀"
        onClicked: row.panel.pick(row.title,labels,row.choices.indexOf(row.value),i=>row.set(row.choices[i]),row.option)
        onReset: row.reset()
      }
    }
  }
  Component {
    id: colorField
    Item {
      Press {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        text: row.value || row.panel.t("Авто","Auto")
        onReset: row.reset()
        onClicked: row.panel.prompt(row.title,row.value,s=>{
          if (!O.valid(row.option,s)) return false
          row.set(s); return true
        },true)
        Rectangle {
          anchors.left: parent.left; anchors.leftMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
          width: Style.space(14); height: width; radius: width/2
          color: row.value || row.panel.accent
        }
      }
    }
  }
}
