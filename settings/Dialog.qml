import QtQuick
import qs.Commons
import qs.Commons as Commons
import "." as Local
import "../Options.js" as O

Rectangle {
  id: dialog
  required property var panel
  property var request: ({})
  property bool invalid: false
  property int limit: 60
  readonly property var matches: (request.labels||[]).map((text,key)=>({text,key})).filter(o=>
    !search.visible || o.text.toLowerCase().includes(search.text.trim().toLowerCase()))
  visible: !!request.action
  color: Util.alpha(panel.paper,request.key==="style"?0.25:0.78)
  radius: Style.space(16)
  function open(data) {
    invalid=false
    limit=60
    request=data
    field.text=data.value || ""
    search.text=""
    view.contentY=0
    if (field.visible) { field.editor.forceActiveFocus(); field.editor.selectAll() }
    else if (search.visible) search.editor.forceActiveFocus()
    else dialog.forceActiveFocus()
  }
  function cancel() {
    panel.trial=""
    request={}
    panel.surface.forceActiveFocus()
  }
  function submit(i) {
    const fn=request.action
    const result=fn(request.labels ? i : field.text.trim())
    if (result===false) invalid=true
    else if (request.action===fn) cancel()
  }
  MouseArea { anchors.fill: parent; onClicked: dialog.cancel() }
  Rectangle {
    width: Math.min(parent.width-24,Style.space(414))
    height: Math.min(parent.height-24,content.height+Style.space(36))
    anchors.centerIn: parent
    anchors.verticalCenterOffset: dialog.request.key==="style" ? (parent.height-height)/2-Style.space(14) : 0
    radius: Style.space(13); color: dialog.panel.paper; border.color: Commons.Color.popups.border
    MouseArea { anchors.fill: parent }
    Flickable {
      id: view
      anchors.fill: parent; anchors.margins: Style.space(18); clip: true
      boundsBehavior: Flickable.StopAtBounds; contentHeight: content.height
      Column {
        id: content
        width: parent.width; spacing: Style.space(7)
        Local.Caption {
          text: dialog.request.title || ""; font.bold: true; width: parent.width
          wrapMode: Text.Wrap; bottomPadding: Style.space(8)
        }
        Local.Input {
          id: search
          visible: (dialog.request.labels?.length||0)>12
          width: parent.width
          placeholder: dialog.panel.t("Фильтр","Filter")
          editor.onTextChanged: { dialog.limit=60; view.contentY=0 }
          onAccepted: if (dialog.matches.length===1) dialog.submit(dialog.matches[0].key)
        }
        Repeater {
          model: dialog.matches.slice(0,dialog.limit)
          Local.Press {
            required property var modelData
            readonly property int index: modelData.key
            text: modelData.text; alignLeft: true; selected: index===dialog.request.selected
            width: parent.width; height: Style.space(36)
            onClicked: dialog.submit(index)
            onHoveredChanged: if (dialog.request.key==="style") dialog.panel.trial=hovered?O.enums.style[index]:""
            Row {
              visible: dialog.request.key==="style"
              anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: Style.space(12)
              property string kind: O.enums.style[parent.index] || ""
              spacing: kind==="connected"?0:Style.space(3)
              Repeater {
                model: parent.visible?3:0
                Rectangle {
                  required property int index
                  width: Style.space(parent.kind==="compact"?18:24); height: Style.space(18)
                  radius: height/2
                  color: Util.alpha(dialog.panel.accent,parent.kind==="outline" || (index && parent.kind==="minimal") ? 0 : index?0.16:parent.kind==="soft"?0.5:1)
                  border.color: parent.kind==="outline"?dialog.panel.accent:"transparent"
                  Local.Caption {
                    anchors.centerIn: parent
                    text: parent.parent.kind==="icons"?"◆":String(parent.index+1)
                    color: parent.index || parent.parent.kind==="outline"?dialog.panel.ink:dialog.panel.paper
                  }
                }
              }
            }
          }
        }
        Local.Press {
          visible: dialog.matches.length>dialog.limit
          width: parent.width
          text: dialog.panel.t("Показать ещё","Show more")+"   ·   "+(dialog.matches.length-dialog.limit)
          onClicked: dialog.limit+=60
        }
        Local.Caption {
          visible: search.visible && !dialog.matches.length
          text: dialog.panel.t("Ничего не найдено","No matches")
        }
        Local.Input {
          id: field
          width: parent.width
          visible: dialog.request.value!==undefined
          placeholder: dialog.request.paint ? "#RRGGBB" : ""
          onAccepted: dialog.submit(-1)
        }
        Row {
          visible: !!dialog.request.paint; spacing: Style.space(6)
          Repeater {
            model: [Commons.Color.accent,Commons.Color.foreground,Commons.Color.background,Commons.Color.urgent,Commons.Color.popups.border]
            Rectangle {
              required property color modelData
              color: modelData; width: Style.space(28); height: width; radius: width/2
              border.color: Util.alpha(dialog.panel.ink,0.28)
              MouseArea { anchors.fill: parent; onClicked: field.text=parent.color.toString().slice(-7) }
            }
          }
          Local.Press { text: dialog.panel.t("Авто","Auto"); onClicked: field.text="" }
        }
        Local.Caption {
          width: parent.width; wrapMode: Text.Wrap
          visible: !!dialog.request.paint && /^#[\da-f]{6}$/i.test(field.text) &&
            dialog.panel.preview.colors.contrast(Qt.color(field.text),dialog.panel.paper)<3
          text: dialog.panel.t("Низкий контраст с фоном. Попробуйте ","Low contrast with background. Try ")+dialog.panel.ink
        }
        Local.Caption {
          visible: dialog.invalid; color: Commons.Color.urgent
          text: dialog.panel.t("Проверьте значение или имя","Check the value or name")
        }
        Row {
          anchors.right: parent.right; spacing: Style.space(6)
          Local.Press { text: dialog.panel.t("Отмена","Cancel"); subtle: true; onClicked: dialog.cancel() }
          Local.Press { visible: !dialog.request.labels; text: dialog.panel.t("Применить","Apply"); selected: true; onClicked: dialog.submit(-1) }
        }
      }
    }
  }
}
