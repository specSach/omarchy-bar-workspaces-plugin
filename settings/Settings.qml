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
  readonly property alias archive: timeline
  readonly property alias tips: tooltip
  readonly property color ink: Commons.Color.popups.text
  readonly property color paper: Commons.Color.popups.background
  readonly property color accent: demo.colors.readable(paper,Commons.Color.accent,ink)
  readonly property var opts: O.resolve(host.settings,store.data,"")
  readonly property bool ru: opts.language === "ru"
  readonly property int pad: Style.space(frame.width < Style.space(640) ? 12 : 24)
  property int page: 11
  property string comparison: ""
  readonly property var reference: Object.assign(O.defaults(),store.data.presets[comparison]||{})
  readonly property var changed: C.fields.filter(s=>opts[s[0]]!==reference[s[0]])
  property bool modifiedOnly: false
  property string highlight: ""
  property var reviewing: null
  property int lesson: 0
  readonly property string profileName: {
    const saved=Object.keys(store.data.presets).find(k=>matches(store.data.presets[k]))
    if (saved) return saved
    const built=C.presets.find(p=>matches(p[3]))
    return built?built[0]:t("Свой профиль","Custom")
  }
  function matches(values) {
    const ref=Object.assign(O.defaults(),values)
    return Object.keys(ref).every(k=>O.globalKeys.includes(k) || opts[k]===ref[k])
  }
  function openProfiles() {
    const names=Object.keys(store.data.presets)
    pick(t("Выбрать профиль","Choose profile"),C.presets.map(p=>p[0]).concat(names),-1,i=>
      use(i<C.presets.length?C.presets[i][3]:store.data.presets[names[i-C.presets.length]]))
  }
  function favorite(k,dir) {
    if (!store.favorite("favorites",k,dir)) return
    if (!dir && store.data.favorites.includes(k)) timeline.introduced=true
  }
  function colorPrompt(title,value,action) {
    tooltip.hide()
    paletteEditor.setSource(Qt.resolvedUrl("ColorPicker.qml"),{panel,title,value,action:v=>{
      if (action(v)===false) return false
      if (v) { timeline.recent=[v].concat(timeline.recent.filter(x=>x!==v)).slice(0,8); timeline.persist() }
      return true
    }})
  }
  function iconsPrompt(value,action) {
    tooltip.hide()
    paletteEditor.setSource(Qt.resolvedUrl("Icons.qml"),{panel,value,action})
  }
  function closePicker() { paletteEditor.source=""; frame.forceActiveFocus() }
  function scrollTop() { scroll.contentY=0 }
  function reveal(item) {
    const pos=item.mapToItem(scroll.contentItem,0,0).y
    if (pos<scroll.contentY) scroll.contentY=pos
    else if (pos+item.height>scroll.contentY+scroll.height) scroll.contentY=pos+item.height-scroll.height
  }
  function launchTool(tool) {
    if (store.error) return
    host.nextTool=tool
    host.dismissSettings()
  }
  function chooseApp(action) {
    const apps=host.installedApps()
    pick(t("Выберите приложение","Choose application"),apps.map(a=>a.name+" · "+a.id),-1,i=>action(apps[i]))
  }
  function chooseTarget(action,disable) {
    const list=host.screenTargets()
    const labels=list.map(d=>d.screen+"   ·   "+t("Стол ","Workspace ")+d.slot)
    if (disable) labels.unshift(t("Выключено","Off"))
    pick(t("Куда поместить?","Choose destination"),labels,-1,i=>action(list[i-(disable?1:0)]||null))
  }
  property bool closing: false
  property string trial: ""
  function t(ru,en) { return panel.ru ? ru : en }
  function flush() {
    closing = true
    if (timeline.lastPage!==page) { timeline.lastPage=page; timeline.persist() }
    store.flush()
    if (store.error && host.nextTool) {
      host.nextTool=""
      closing=false
      return false
    }
    return !store.writing
  }
  function navigate(i) {
    tooltip.hide()
    reviewing=null
    modifiedOnly=false
    page = i
    frame.forceActiveFocus()
    scroll.contentY = 0
    if (i===8) Qt.callLater(()=>body.item?.find?.())
    demo.scenario=i===3 ? 6 : 0
    if (i===12) { lesson=0; timeline.introduced=true; timeline.persist() }
  }
  Component.onCompleted: Qt.callLater(restorePage)
  function restorePage() {
    if (opts.rememberPage && C.navigation.includes(timeline.lastPage)) navigate(timeline.lastPage)
  }
  function pick(title,labels,selected,action,key) {
    dialog.open({title,labels,selected,action,key})
  }
  function prompt(title,value,action,paint) { dialog.open({title,value,action,paint}) }
  function confirm(title,action) { dialog.open({title,action}) }
  function dismiss() {
    if (paletteEditor.item) closePicker()
    else if (dialog.visible) dialog.cancel()
    else host.dismissSettings()
  }
  function profile() { return O.profile(opts) }
  function use(values) {
    const next=Object.assign(O.profile(O.defaults()),O.profile(values))
    for (const k of O.globalKeys) if (k in store.data.values) next[k]=store.data.values[k]
    return store.apply(Object.assign({},store.data,{values:next}))
  }
  function reset(all) {
    const values=Object.assign({},store.data.values)
    for (const spec of C.sections[page]) delete values[spec[0]]
    store.apply(all ? O.blank() : Object.assign({},store.data,{values},page===2?{order:[]}:page===3?{parts:O.blank().parts}:{}))
  }
  Local.Archive { id: timeline }
  Local.Store {
    id: store
    host: panel.host
    archive: timeline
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
        readonly property alias hintController: tooltip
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
          if (dialog.visible || paletteEditor.item) return
          if (e.key===Qt.Key_F1) { panel.navigate(12); e.accepted=true; return }
          if (!(e.modifiers & Qt.ControlModifier)) return
          if (e.key===Qt.Key_F) panel.navigate(8)
          else if (e.key===Qt.Key_Z) store.history(!!(e.modifiers & Qt.ShiftModifier))
          else if (e.key===Qt.Key_P) demo.play()
          else if (e.key>=Qt.Key_1 && e.key<=Qt.Key_9) panel.navigate(e.key-Qt.Key_1)
          else return
          e.accepted=true
        }
        Item {
          id: main
          enabled: !dialog.visible && !paletteEditor.item
          anchors.fill: parent
          Item {
            id: top
            width: parent.width; height: Style.space(60)
            Local.Caption {
              x: panel.pad; height: parent.height; width: actions.x-x
              text: "󰍹   Workspaces NT"
              font.bold: true; font.pixelSize: Style.font.subtitle
            }
            Row {
              id: actions
              anchors.verticalCenter: parent.verticalCenter
              anchors.right: parent.right; anchors.rightMargin: Style.space(14)
              spacing: Style.space(5)
              Local.Press {
                visible: frame.width>Style.space(660)
                text: panel.profileName+"   󰅀"; width: Math.min(implicitWidth,Style.space(180))
                hint: panel.t("Сменить общий профиль","Switch global profile")
                onClicked: panel.openProfiles()
              }
              Local.Press { text: "󰕍"; hint: panel.t("Отменить","Undo")+" · Ctrl + Z"; enabled: store.undo.length>0; onClicked: store.history(false) }
              Local.Press { text: "󰑏"; hint: panel.t("Повторить","Redo")+" · Ctrl + Shift + Z"; enabled: store.redo.length>0; onClicked: store.history(true) }
              Local.Press { text: "RU"; selected: panel.ru; subtle: true; onClicked: store.change("language","ru") }
              Local.Press { text: "EN"; selected: !panel.ru; subtle: true; onClicked: store.change("language","en") }
              Local.Press { text: "󰋖"; hint: panel.t("Справка","Help")+" · F1"; subtle: true; onClicked: panel.navigate(12) }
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
              id: nav
              contentHeight: tabs.height; boundsBehavior: Flickable.StopAtBounds; clip: true
              Controls.ScrollBar.vertical: Controls.ScrollBar { width: Style.space(4) }
              Column {
                id: tabs
                width: parent.width; spacing: Style.space(1)
                Repeater {
                  model: C.navigation
                  Column {
                    required property var modelData
                    readonly property int index: modelData
                    readonly property var tab: C.tabs[index]
                    width: tabs.width
                    Rectangle {
                      visible: [0,4,14,12].includes(parent.index)
                      height: Style.space(9); width: parent.width; color: "transparent"
                      Rectangle { color: Util.alpha(panel.ink,0.1); width: parent.width-16; height: 1; anchors.centerIn: parent }
                    }
                    Local.Press {
                      width: parent.width; height: Style.space(28)
                      selected: panel.page===parent.index; subtle: true; alignLeft: side.width>100
                      accent: panel.accent
                      hint: panel.t(parent.tab[1],parent.tab[2])
                      text: parent.tab[0]+(alignLeft?"   "+hint:"")
                      onClicked: panel.navigate(parent.index)
                      function reveal() {
                        if (!selected && !activeFocus) return
                        const pos=mapToItem(tabs,0,0).y
                        if (pos<nav.contentY) nav.contentY=pos
                        else if (pos+height>nav.contentY+nav.height) nav.contentY=pos+height-nav.height
                      }
                      onSelectedChanged: if (selected) Qt.callLater(reveal)
                      onActiveFocusChanged: if (activeFocus) reveal()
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
              text: store.error ? "⚠ "+store.error+" ↻" : timeline.failed ? panel.t("Ошибка истории","History error") : store.saving ? "… "+panel.t("Сохранение","Saving") : "󰄬   "+panel.t("Сохранено","Saved")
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
                height: parent.height; width: parent.width-reset.width-filter.width
                font.pixelSize: Style.font.subtitle; font.bold: true
                text: panel.modifiedOnly?panel.t("Изменённые","Changed settings"):panel.t(C.tabs[panel.page][1],C.tabs[panel.page][2])
              }
              Local.Press {
                id: filter
                visible: panel.page<6 || panel.page===11
                anchors.right: reset.left; anchors.verticalCenter: parent.verticalCenter
                width: visible ? implicitWidth : 0
                text: "󰈲  "+panel.changed.length
                hint: panel.t("Показать изменённые настройки","Show changed settings")
                selected: panel.modifiedOnly
                onClicked: { panel.modifiedOnly=!panel.modifiedOnly; scroll.contentY=0 }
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
              visible: panel.page<6 || [7,8,11,12].includes(panel.page) || !!panel.reviewing
              height: visible ? Math.min(implicitHeight,parent.height*0.42) : 0
            }
            Flickable {
              id: scroll
              anchors.top: demo.bottom; anchors.topMargin: Style.space(12)
              anchors.bottom: parent.bottom; width: parent.width
              boundsBehavior: Flickable.StopAtBounds; clip: true
              contentHeight: body.height
              onContentYChanged: tooltip.hide()
              Controls.ScrollBar.vertical: Controls.ScrollBar { width: Style.space(6) }
              Loader {
                id: body
                width: parent.width-Style.space(12)
                readonly property string file: panel.page===9?"News.qml":panel.page===6||panel.page===7?"Profiles.qml":
                  panel.page===12 || panel.page===13 ? "Guide.qml": panel.page>=15?"Workflows.qml":"Fields.qml"
                onFileChanged: setSource(Qt.resolvedUrl(file),{panel})
                Component.onCompleted: if (!item) setSource(Qt.resolvedUrl(file),{panel})
                onLoaded: entrance.restart()
                NumberAnimation { id: entrance; target: body; property: "opacity"; from: 0.6; to: 1; duration: Style.duration(130); easing.type: Easing.OutCubic }
              }
            }
          }
        }
        Local.Dialog { id: dialog; panel: panel; anchors.fill: parent; onVisibleChanged: if (visible && tooltip) tooltip.hide() }
        Loader { id: paletteEditor; anchors.fill: parent }
        Local.Tip { id: tooltip; panel: panel }
      }
    }
  }
}
