import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "." as Local
import "../Options.js" as O

Local.Picker {
  id: picker
  property real hue: 0
  property real sat: 0
  property real light: 1
  property real alpha: 1
  readonly property color sample: Qt.hsva(hue,sat,light,alpha)
  readonly property string hex: sample.toString()
  chosen: hex
  valid: !invalid
  property bool invalid: false
  function load(v) {
    if (!v || !O.valid("accent",v)) { invalid=true; return }
    const c=Qt.color(v)
    if (c.hsvHue>=0) hue=c.hsvHue
    sat=c.hsvSaturation; light=c.hsvValue; alpha=c.a
    invalid=false
  }
  function parse(s) {
    const parts=s.split(",").map(x=>Number(x.trim()))
    if (/^\d{1,3}\s*,\s*\d{1,3}\s*,\s*\d{1,3}$/.test(s) && parts.every(n=>n<256)) {
      load(Qt.rgba(parts[0]/255,parts[1]/255,parts[2]/255,alpha).toString())
    } else load(s.trim())
  }
  Component.onCompleted: load(value||panel.accent.toString())
  Flickable {
    anchors.fill: parent; contentHeight: stack.height; boundsBehavior: Flickable.StopAtBounds
    Column {
      id: stack
      width: parent.width; spacing: Style.space(8)
      Rectangle {
        width: parent.width; height: Style.space(124)
        color: Qt.hsva(picker.hue,1,1,1); clip: true
        Rectangle {
          anchors.fill: parent
          gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "white" } GradientStop { position: 1; color: "#00ffffff" } }
        }
        Rectangle {
          anchors.fill: parent
          gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "black" } }
        }
        Rectangle {
          width: 14; height: width; radius: 7; border.width: 2; border.color: picker.light>0.6?"black":"white"
          x: picker.sat*parent.width-width/2; y: (1-picker.light)*parent.height-height/2
          color: picker.sample
        }
        MouseArea {
          anchors.fill: parent; preventStealing: true
          function update(m) {
            picker.sat=Util.clamp(m.x/width,0,1); picker.light=1-Util.clamp(m.y/height,0,1); picker.invalid=false
          }
          onPressed: m=>update(m)
          onPositionChanged: m=>{ if (pressed) update(m) }
        }
      }
      Row {
        width: parent.width; spacing: Style.space(8)
        Local.Caption { text: picker.panel.t("Оттенок","Hue"); width: Style.space(105); height: Style.space(30) }
        Ui.PanelSlider {
          width: parent.width-Style.space(120); height: Style.space(30); value: picker.hue; step: 0.01
          fillColor: Qt.hsva(picker.hue,1,1,1); onMoved: n=>picker.hue=n
        }
      }
      Row {
        width: parent.width; spacing: Style.space(8)
        Local.Caption { text: "Alpha "+Math.round(100*picker.alpha)+"%"; width: Style.space(105); height: Style.space(30) }
        Ui.PanelSlider { width: parent.width-Style.space(120); height: Style.space(30); value: picker.alpha; step: 0.01; onMoved: n=>picker.alpha=n }
      }
      Row {
        width: parent.width; spacing: Style.space(6)
        Rectangle { width: Style.space(35); height: width; color: picker.sample; radius: 6; border.color: picker.panel.ink }
        Local.Input {
          id: valueInput
          width: parent.width-Style.space(100); placeholder: "#RRGGBB / #AARRGGBB / R,G,B"
          editor.onTextEdited: picker.parse(text)
          Binding { target: valueInput; property: "text"; value: picker.hex; when: !valueInput.editor.activeFocus && !picker.invalid; restoreMode: Binding.RestoreNone }
        }
        Local.Press {
          text: picker.panel.prefs.data.swatches.includes(picker.hex)?"󰓎":"󰓒"
          hint: picker.panel.t("Избранные цвета","Favorite colors")
          onClicked: picker.panel.prefs.favorite("swatches",picker.hex,0)
        }
      }
      Local.Caption {
        readonly property color blended: Util.mix(picker.panel.paper,Util.alpha(picker.sample,1),picker.alpha)
        readonly property real ratio: picker.panel.preview.colors.contrast(blended,picker.panel.paper)
        width: parent.width; wrapMode: Text.Wrap
        text: picker.invalid?"#RRGGBB / #AARRGGBB / 255, 40, 100":
          "RGB "+[picker.sample.r,picker.sample.g,picker.sample.b].map(n=>Math.round(255*n)).join(", ")+"   ·   "+ratio.toFixed(2)+":1 "+
          (ratio<3?picker.panel.t("Низкий контраст с фоном","Low contrast on background"):"✓")
      }
      Repeater {
        model: [[Commons.Color.accent,Commons.Color.foreground,Commons.Color.background,Commons.Color.urgent,Commons.Color.warning,Commons.Color.muted].map(c=>c.toString()),picker.panel.archive.recent,picker.panel.prefs.data.swatches]
        Flow {
          required property var modelData
          required property int index
          visible: modelData.length>0; width: stack.width; spacing: Style.space(5)
          Local.Caption { text: picker.panel.t(["Тема","Недавние","Избранные"],["Theme","Recent","Favorites"])[parent.index]; width: Style.space(90); height: Style.space(26) }
          Repeater {
            model: parent.modelData
            Rectangle {
              required property string modelData
              color: modelData; radius: 5; width: Style.space(26); height: width
              border.color: Util.alpha(picker.panel.ink,0.4)
              MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.load(parent.modelData) }
            }
          }
        }
      }
    }
  }
}
