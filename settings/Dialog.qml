import QtQuick
import qs.Commons
import qs.Commons as Commons
import "." as Local
import "../Options.js" as O
import ".." as Plugin

Rectangle {
  id: dialog
  required property var panel
  property var request: ({})
  property bool invalid: false
  readonly property bool gallery: request.key==="style"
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
    width: Math.min(parent.width-24,Style.space(dialog.gallery?550:414))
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
        Grid {
          width: parent.width
          columns: dialog.gallery && width>=Style.space(452)?2:1
          spacing: Style.space(7)
          Repeater {
          model: dialog.matches.slice(0,dialog.limit)
          Local.Press {
            id: choice
            required property var modelData
            readonly property int index: modelData.key
            readonly property string kind: O.enums.style[index]||""
            text: modelData.text; alignLeft: true; selected: index===dialog.request.selected
            width: (parent.width-(parent.columns-1)*parent.spacing)/parent.columns
            height: Style.space(dialog.gallery?56:36)
            onClicked: dialog.submit(index)
            onHoveredChanged: if (dialog.gallery) dialog.panel.trial=hovered?kind:""
            onActiveFocusChanged: if (dialog.gallery) dialog.panel.trial=activeFocus?kind:""
            Rectangle {
              visible: dialog.gallery && choice.kind==="connected"
              anchors.fill: miniature
              radius: height/2; color: Util.alpha(dialog.panel.ink,0.12)
            }
            Row {
              id: miniature
              visible: dialog.gallery
              anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: Style.space(12)
              spacing: choice.kind==="connected"?0:Style.space(3)
              Repeater {
                model: parent.visible?3:0
                Rectangle {
                  id: slot
                  required property int index
                  readonly property bool logo: choice.kind!=="numbers" && index!==2
                  width: Style.space(choice.kind==="compact"?24:logo && choice.kind!=="icons"?36:21)
                  height: Style.space(20)
                  radius: height/2
                  color: Util.alpha(dialog.panel.accent,choice.kind==="outline" || (index && ["minimal","connected"].includes(choice.kind)) ? 0 : index?0.14:choice.kind==="soft"?0.52:1)
                  border.color: choice.kind==="outline"?dialog.panel.accent:"transparent"
                  Row {
                    anchors.centerIn: parent
                    spacing: Style.space(choice.kind==="compact"?1:3)
                    Local.Caption {
                      visible: choice.kind!=="icons" || !slot.logo
                      text: String(slot.index+1); font.pixelSize: Style.space(11)
                      color: slot.index || choice.kind==="outline"?dialog.panel.ink:dialog.panel.paper
                    }
                    Plugin.AppIcon {
                      id: image
                      visible: slot.logo
                      width: Style.space(13); height: width
                      readonly property string app: slot.index?"telegram":"foot"
                      iconUrl: slot.logo?dialog.panel.host.iconFor({id:app,icon:app}):""
                      Local.Caption {
                        anchors.centerIn: parent; visible: image.missing
                        text: slot.index?"T":"F"
                        color: slot.index || choice.kind==="outline"?dialog.panel.ink:dialog.panel.paper
                      }
                    }
                  }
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
