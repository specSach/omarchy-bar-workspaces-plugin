import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "." as Local
import "../Options.js" as O
import "Catalog.js" as C

Item {
  id: panel
  required property var host
  readonly property alias prefs: store
  readonly property alias preview: demo
  readonly property alias surface: frame
  readonly property alias updates: news
  readonly property color ink: Commons.Color.popups.text
  readonly property color paper: Commons.Color.popups.background
  readonly property color accent: demo.colors.readable(paper,Commons.Color.accent,ink)
  readonly property var opts: O.resolve(host.settings,store.data,"")
  readonly property bool ru: opts.language === "ru"
  readonly property int pad: Style.space(frame.width < Style.space(640) ? 12 : 24)
  property int page: 0
  property bool closing: false
  property string trial: ""
  function t(ru,en) { return panel.ru ? ru : en }
  function flush() {
    closing = true
    store.flush()
    return !store.writing
  }
  function navigate(i) {
    page = i
    frame.forceActiveFocus()
    scroll.contentY = 0
    if (i===8) Qt.callLater(()=>body.item?.find?.())
    if (i===3) demo.scenario=6
    else if (demo.scenario===6) demo.scenario=0
  }
  function pick(title,labels,selected,action,key) {
    dialog.open({title,labels,selected,action,key})
  }
  function prompt(title,value,action,paint) { dialog.open({title,value,action,paint}) }
  function confirm(title,action) { dialog.open({title,action}) }
  function dismiss() {
    if (dialog.visible) dialog.cancel()
    else host.dismissSettings()
  }
  function profile() {
    const copy=Object.assign({},opts)
    delete copy.language
    delete copy.autoCheck
    return copy
  }
  function use(values) {
    const next=Object.assign(O.defaults(),values,{language:opts.language,autoCheck:opts.autoCheck})
    return store.apply(Object.assign({},store.data,{values:next}))
  }
  function reset(all) {
    const values=Object.assign({},store.data.values)
    for (const spec of C.sections[page]) delete values[spec[0]]
    store.apply(all ? O.blank() : Object.assign({},store.data,{values},page===2?{rules:{}}:{}))
  }
  Local.Store {
    id: store
    host: panel.host
    onWritingChanged: if (!writing && panel.closing) Qt.callLater(panel.host.dismissSettings)
  }
  Local.Updates { id: news; panel: panel }
  PanelWindow {
    id: win
    screen: panel.host.QsWindow.window?.screen || Quickshell.screens[0]
    visible: !panel.closing && !panel.host.locked
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "omarchy-workspaces-settings"
    Rectangle {
      anchors.fill: parent
      color: Util.alpha(Commons.Color.background,0.54)
      MouseArea { anchors.fill: parent; onClicked: panel.dismiss() }
      Rectangle {
        id: frame
        width: Math.min(parent.width-Style.space(24),Style.space(900))
        height: Math.min(parent.height-Style.space(30),Style.space(674))
        anchors.centerIn: parent
        color: panel.paper
        border.color: Commons.Color.popups.border
        radius: Style.space(16)
        focus: true
        clip: true
        NumberAnimation on opacity { from: 0; to: 1; duration: Style.duration(170); easing.type: Easing.OutCubic }
        MouseArea { anchors.fill: parent }
        Keys.onEscapePressed: panel.dismiss()
        Keys.onPressed: e => {
          if (dialog.visible || !(e.modifiers & Qt.ControlModifier)) return
          if (e.key===Qt.Key_F) panel.navigate(8)
          else if (e.key===Qt.Key_Z) store.history(!!(e.modifiers & Qt.ShiftModifier))
          else if (e.key===Qt.Key_P) demo.play()
          else if (e.key>=Qt.Key_1 && e.key<=Qt.Key_9) panel.navigate(e.key-Qt.Key_1)
          else return
          e.accepted=true
        }
        Item {
          id: main
          enabled: !dialog.visible
          anchors.fill: parent
          Item {
            id: top
            width: parent.width; height: Style.space(60)
            Local.Caption {
              x: panel.pad; height: parent.height; width: actions.x-x
              text: "󰍹   Workspaces"
              font.bold: true; font.pixelSize: Style.font.subtitle
            }
            Row {
              id: actions
              anchors.verticalCenter: parent.verticalCenter
              anchors.right: parent.right; anchors.rightMargin: Style.space(14)
              spacing: Style.space(5)
              Local.Press { text: "󰕍"; hint: panel.t("Отменить","Undo"); enabled: store.undo.length>0; onClicked: store.history(false) }
              Local.Press { text: "󰑏"; hint: panel.t("Повторить","Redo"); enabled: store.redo.length>0; onClicked: store.history(true) }
              Local.Press { text: "RU"; selected: panel.ru; subtle: true; onClicked: store.change("language","ru") }
              Local.Press { text: "EN"; selected: !panel.ru; subtle: true; onClicked: store.change("language","en") }
              Local.Press { text: "󰅖"; hint: panel.t("Закрыть","Close"); subtle: true; onClicked: panel.dismiss() }
            }
            Rectangle { width: parent.width-2; x: 1; anchors.bottom: parent.bottom; height: 1; color: Util.alpha(panel.ink,0.11) }
          }
          Item {
            id: side
            width: Style.space(frame.width < Style.space(635) ? 64 : 202)
            anchors.top: top.bottom; anchors.bottom: parent.bottom
            Rectangle { anchors.right: parent.right; height: parent.height-Style.space(14); width: 1; color: Util.alpha(panel.ink,0.1) }
            Flickable {
              anchors.fill: parent; anchors.margins: Style.space(12); anchors.bottomMargin: Style.space(54)
              contentHeight: tabs.height; boundsBehavior: Flickable.StopAtBounds; clip: true
              Column {
                id: tabs
                width: parent.width; spacing: Style.space(3)
                Repeater {
                  model: C.tabs
                  Column {
                    required property var modelData
                    required property int index
                    width: tabs.width
                    Rectangle {
                      visible: parent.index===7 || parent.index===9
                      height: Style.space(15); width: parent.width; color: "transparent"
                      Rectangle { color: Util.alpha(panel.ink,0.1); width: parent.width-16; height: 1; anchors.centerIn: parent }
                    }
                    Local.Press {
                      width: parent.width; height: Style.space(38)
                      selected: panel.page===parent.index; subtle: true; alignLeft: side.width>100
                      accent: panel.accent
                      hint: panel.t(parent.modelData[1],parent.modelData[2])
                      text: parent.modelData[0]+(alignLeft?"   "+hint:"")
                      onClicked: panel.navigate(parent.index)
                      Rectangle {
                        visible: parent.parent.index===9 && news.unread
                        color: panel.accent; radius: width/2; width: Style.space(7); height: width
                        anchors.right: parent.right; anchors.rightMargin: Style.space(8); anchors.verticalCenter: parent.verticalCenter
                      }
                    }
                  }
                }
              }
            }
            Local.Press {
              anchors.bottom: parent.bottom; anchors.bottomMargin: Style.space(13); x: Style.space(12)
              width: parent.width-x*2; alignLeft: side.width>100; subtle: true
              text: store.error ? "⚠ "+store.error+" ↻" : store.saving ? "… "+panel.t("Сохранение","Saving") : "󰄬   "+panel.t("Сохранено","Saved")
              ink: store.error ? Commons.Color.urgent : Util.alpha(panel.ink,0.7)
              onClicked: if (store.error) store.reload()
            }
          }
          Item {
            id: pageArea
            anchors.left: side.right; anchors.top: top.bottom; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: panel.pad; anchors.topMargin: Style.space(14)
            Item {
              id: heading
              height: Style.space(38); width: parent.width
              Local.Caption {
                height: parent.height; width: parent.width-reset.width
                font.pixelSize: Style.font.subtitle; font.bold: true
                text: panel.t(C.tabs[panel.page][1],C.tabs[panel.page][2])
              }
              Local.Press {
                id: reset
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                subtle: true; visible: panel.page<6; width: visible ? implicitWidth : 0
                text: "󰑐  "+panel.t("Сбросить","Reset")
                onClicked: panel.confirm(panel.t("Сбросить раздел?","Reset section?"),()=>panel.reset(false))
              }
            }
            Local.Preview {
              id: demo
              panel: panel
              anchors.top: heading.bottom; anchors.topMargin: Style.space(8)
              width: parent.width
              visible: panel.page<6 || panel.page===7 || panel.page===8
              height: visible ? Math.min(implicitHeight,parent.height*0.42) : 0
            }
            Flickable {
              id: scroll
              anchors.top: demo.bottom; anchors.topMargin: Style.space(12)
              anchors.bottom: parent.bottom; width: parent.width
              boundsBehavior: Flickable.StopAtBounds; clip: true
              contentHeight: body.height
              Controls.ScrollBar.vertical: Controls.ScrollBar { width: Style.space(6) }
              Loader {
                id: body
                width: parent.width-Style.space(12)
                readonly property string file: panel.page===9?"News.qml":panel.page===6||panel.page===7?"Profiles.qml":"Fields.qml"
                onFileChanged: setSource(Qt.resolvedUrl(file),{panel})
                Component.onCompleted: if (!item) setSource(Qt.resolvedUrl(file),{panel})
              }
            }
          }
        }
        Local.Dialog { id: dialog; panel: panel; anchors.fill: parent }
      }
    }
  }
}
