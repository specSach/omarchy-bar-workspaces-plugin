import QtQuick
import Quickshell
import qs.Commons
import ".." as Plugin
import "../Options.js" as O
import "../WorkspaceModel.js" as Apps

Rectangle {
  id: sample
  required property var panel
  readonly property var opts: !panel.opts ? O.defaults() : panel.reviewing ? O.resolve(panel.host.settings,panel.reviewing,"") :
    panel.trial ? Object.assign({},panel.opts,{style:panel.trial}) : panel.opts
  readonly property var config: panel.reviewing || panel.prefs.data
  property int scenario: 0
  property int movedTo: 1
  property int windowIndex: 0
  property bool extra: false
  property bool transferred: false
  property var pointed: null
  readonly property alias flight: ghost
  readonly property bool quickActions: panel.simple || panel.page===5
  readonly property bool hasIcons: opts.style!=="numbers" && opts.icons!=="none" && !["apps","full"].includes(opts.privacy)
  readonly property bool available: visible
  readonly property var focusClient: scenario===2 ? delegates.itemAt(ids.indexOf(2))?.apps[0]?.windows[windowIndex]||null:null
  function hiddenApp(id) { return opts.icons==="none" || opts.style==="numbers" || Apps.masked(opts,config.rules,id) || config.rules[id]?.policy==="hide" }
  onScenarioChanged: { movedTo=1; windowIndex=0; extra=false; transferred=false; dragWindow=null; ghost.cancel() }
  property int selected: 2
  readonly property var scenarios: panel.t(
    ["Обычный","Много окон","Группы","Пустые столы","Перенос","Срочное окно","Карточка","Вертикально"],
    ["Normal","Overflow","Groups","Empty slots","Move","Urgent","Card","Vertical"])
  readonly property bool vertical: scenario === 7
  readonly property var ids: idKey ? idKey.split(",").map(Number) : []
  readonly property string idKey: {
    const own = new Map()
    for (let i=1;i<=5;i++) own.set(i,(scenario===4 && i===1) || workspaceById(i).toplevels.values.length > 0)
    return O.ids(opts,0,selected,own,[]).join(",")
  }
  readonly property var capacities: {
    const sizes=ids.map(id=>{
      if (opts.style==="numbers" || opts.icons==="none" || (opts.icons==="active" && id!==selected)) return 0
      const windows=workspaceById(id).toplevels.values
      const count=opts.group ? new Set(windows.map(w=>w.wayland.appId)).size : windows.length
      return Math.min(opts.maxIcons+(opts.overflow?1:0),count)
    })
    return opts.fixedWidth ? sizes.map(()=>Math.max(...sizes)) : sizes
  }
  readonly property var bar: null
  readonly property var opening: []
  readonly property int slots: 10
  readonly property int block: 0
  readonly property int guestGap: 0
  readonly property int barSize: panel.host.barSize
  readonly property int maxIcons: opts.maxIcons
  readonly property int inset: Math.max(0,Math.floor((barSize-Style.space(opts.height))/2))
  readonly property real dpr: sample.QsWindow.window?.devicePixelRatio || 1
  readonly property int extent: Math.max(8,Math.min(Style.space(opts.iconSize),barSize-inset*2-Style.space(2)))
  readonly property real iconSize: Math.round(extent*dpr)/dpr
  readonly property int pitch: extent + Style.space(opts.iconGap)
  readonly property int numberSize: Style.space((opts.style==="compact"?12:16)+opts.padding*2)
  readonly property var menuTarget: null
  property var dragWindow: null
  readonly property var hovered: pointed
  readonly property color emptyInk: colors.empty || panel.ink
  readonly property alias colors: palette
  readonly property alias ribbon: highlight
  Plugin.ThemePalette { id: palette; options: sample.opts }
  readonly property var names: ["zen-browser","foot","omarchy-agent-opencode","firefox","omarchy-spotify","zed","telegram","chromium","kitty"]
  function workspaceById(id) {
    let list = id===1 ? [6] : id===2 ? [0,1,2] : id===3 ? [4] : []
    if (scenario===0 && transferred) {
      if (id===2) list=[0,2]
      if (id===3) list.push(1)
    }
    if (scenario===0 && extra && id===3) list.push(0)
    if (scenario===1 && id===2) list = [0,1,2,3,4,5,6,7,8]
    if (scenario===2 && id===2) list = [0,0,0,1,1]
    if (scenario===3) list = []
    if (scenario===4) {
      if (id===2) list=[0]
      if (movedTo!==1 && id===1) list=[]
      if (movedTo!==1 && id===movedTo) list.push(6)
    }
    return {toplevels:{values:list.map((n,i)=>({wayland:{appId:names[n]},address:String(100+id*10+i),urgent:scenario===5 && id===1}))}}
  }
  function activeWorkspaceId() { return selected }
  function entryFor(key) { return {id:key,name:key,icon:key} }
  function currentWindow() { return null }
  function iconFor(app) { return panel.host.iconFor(app) }
  function slotOf(id) { return id }
  function pinsFor(id,apps) { return [] }
  function blockOf(id) { return 0 }
  function snap(value,origin) { return panel.host.snap(value,origin) }
  function duration(ms,key) { return Style.duration(O.duration(opts,ms,key)) }
  function move(to) {
    const guide=scenario===4
    const from=guide?movedTo:transferred?3:2
    const source=delegates.itemAt(ids.indexOf(from))
    const dest=delegates.itemAt(ids.indexOf(to))
    const app=source?.tileApps.find(a=>a.id===names[guide?6:1])
    const origin=app?source.iconCenter(app.key,true):-1
    if (guide) movedTo=to
    else transferred=!transferred
    const incoming=dest?.tileApps.find(a=>a.id===app?.id)
    if (origin>=0 && incoming && opts.dragPreview) {
      if (dragWindow) ghost.land(incoming,source,dest,null)
      else ghost.fly(incoming,origin,dest)
    }
  }
  function play() {
    if (scenario===4) move(movedTo===1?2:1)
    else if (scenario===2) windowIndex=(windowIndex+1)%3
    else selected = selected===2 ? 3 : 2
  }
  radius: Style.space(11)
  color: Util.alpha(panel.ink,0.048)
  implicitHeight: Style.space(vertical ? 222 : scenario===6 ? 176 : panel.simple?108:116)
  Behavior on implicitHeight { NumberAnimation { duration: Style.duration(170); easing.type: Easing.OutCubic } }
  Item {
    anchors.fill: parent; anchors.bottomMargin: Style.space(47); clip: true
    Rectangle {
      visible: sample.opts.style==="connected"
      anchors.fill: grid; anchors.margins: sample.inset; radius: Style.space(10)*sample.opts.radius/100
      scale: grid.scale; color: Util.alpha(sample.colors.surface,sample.opts.opacity/100)
    }
    Plugin.FlowHighlight { id: highlight; host: sample; grid: grid; delegates: delegates }
    Grid {
      id: grid
      anchors.centerIn: parent
      anchors.verticalCenterOffset: sample.scenario===6 ? -Style.space(36) : 0
      columns: sample.vertical ? 1 : Math.max(1,sample.ids.length)
      spacing: Style.space(sample.opts.style==="connected"?0:sample.opts.style==="compact"?Math.min(2,sample.opts.gap):sample.opts.gap)
      scale: Math.min(1,(parent.width-12)/Math.max(1,width),(parent.height-6)/Math.max(1,height))
      enabled: false
      Repeater {
        id: delegates
        model: sample.ids
        Plugin.Capsule {
          workspaceId: sample.ids[index] || 1
          controller: sample
        }
      }
    }
    Item {
      anchors.fill: grid; scale: grid.scale
      Plugin.DragPreview { id: ghost; host: sample; pointerArea: area }
    }
    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      property int origin: 0
      function at(m) {
        const p=grid.mapFromItem(this,m.x,m.y)
        return grid.childAt(p.x,p.y)?.workspaceId||0
      }
      onPressed: m=>{
        origin=at(m)
        if (sample.scenario!==4 || m.button!==Qt.RightButton || origin!==sample.movedTo) return
        const source=delegates.itemAt(sample.ids.indexOf(origin))
        const app=source?.appAt(area,m.x,m.y)
        if (app?.id!==sample.names[6]) return
        const p=grid.mapFromItem(area,m.x,m.y)
        ghost.prepare(app,source.iconCenter(app.key),p.x,p.y)
        sample.dragWindow={workspace:{id:origin}}
      }
      onPositionChanged: m=>{
        sample.pointed=delegates.itemAt(sample.ids.indexOf(at(m)))
        if (sample.dragWindow) {
          const p=grid.mapFromItem(area,m.x,m.y)
          ghost.track(p.x,p.y)
        }
      }
      onExited: sample.pointed=null
      onCanceled: sample.dragWindow=null
      onReleased: m=>{
        const dest=at(m)
        if (sample.scenario===4 && m.button===Qt.RightButton && origin===sample.movedTo && dest && dest!==origin) sample.move(dest)
        sample.dragWindow=null
      }
      onClicked: m => {
        if (m.button!==Qt.LeftButton) return
        const id=at(m)
        if (sample.scenario===2 && id===2) sample.play()
        if (id) sample.selected=id
      }
    }
    Rectangle {
      readonly property var target: delegates.itemAt(sample.ids.indexOf(sample.selected))
      readonly property string key: sample.panel.highlight
      visible: !!target && !sample.vertical && grid.scale===1 && ["height","gap","iconGap","padding","iconSize","fontSize","radius","border"].includes(key)
      x: grid.x+(target?.x||0)+(key==="gap"?(target?.width||0):key==="iconSize"||key==="iconGap"?sample.numberSize-Style.space(sample.opts.padding)+(key==="iconGap"?sample.extent:0):0)
      y: grid.y+(sample.barSize-height)/2
      width: key==="gap"?Math.max(2,grid.spacing):key==="iconGap"?Math.max(2,Style.space(sample.opts.iconGap)):
        key==="padding"?Math.max(2,Style.space(sample.opts.padding)):key==="iconSize"?sample.extent:key==="fontSize"?sample.numberSize:target?.width||0
      height: key==="iconSize"?width:sample.barSize-2*sample.inset
      radius: key==="radius"?height*sample.opts.radius/200:2
      color: Util.alpha(sample.panel.accent,0.22)
      border.color: sample.panel.ink
    }
    Rectangle {
      visible: sample.scenario === 6
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      color: sample.colors.card; border.color: sample.colors.cardBorder
      width: Math.min(parent.width-16,Style.space(sample.opts.cardWidth)); height: Style.space(73)
      radius: Style.space(8)
      Caption {
        x: Style.space(12); y: Style.space(8); color: sample.colors.cardText
        text: (sample.opts.showNumber?sample.panel.t("Стол ","Workspace ")+sample.selected:"")+(sample.opts.showLayout?"   tiling":"")
      }
      Caption {
        anchors.right: parent.right; anchors.rightMargin: Style.space(12); y: Style.space(8)
        visible: sample.opts.showCount; color: sample.colors.cardText
        text: sample.panel.t("3 окна","3 windows")
      }
      Rectangle {
        visible: !mockMap.visible
        anchors.bottom: parent.bottom; anchors.bottomMargin: Style.space(6)
        x: Style.space(6); height: Style.space(36); width: parent.width-2*x
        color: Util.alpha(sample.colors.accent,sample.opts.highlight?0.13:0)
        radius: Style.space(5)
        Plugin.AppIcon {
          id: logo
          anchors.verticalCenter: parent.verticalCenter; x: Style.space(6)
          width: Style.space(sample.opts.cardIcon); height: width
          iconUrl: parent.parent.visible && !Apps.masked(sample.opts,sample.config.rules,"zen-browser") ? sample.iconFor({id:"zen-browser",icon:"zen-browser"}) : ""
        }
        Caption {
          anchors.left: logo.right; anchors.leftMargin: Style.space(8); anchors.right: parent.right
          height: parent.height; color: sample.colors.cardText
          text: Apps.masked(sample.opts,sample.config.rules,"zen-browser")?"•••":"Zen Browser"+(!Apps.titles(sample.opts)?"":"  ·  Omarchy Manual")
        }
      }
      Row {
        id: mockMap
        visible: sample.opts.showMap || ["grid","map"].includes(sample.opts.cardStyle)
        x: Style.space(5); anchors.bottom: parent.bottom; anchors.bottomMargin: x
        width: parent.width-2*x; height: Style.space(38); spacing: 2
        Repeater {
          model: 3
          Rectangle {
            required property int index
            width: (mockMap.width-4)*(sample.opts.cardStyle==="grid"?1/3:index===0?0.5:0.25)
            height: mockMap.height; radius: 4; color: Util.alpha(sample.colors.accent,0.12)
            border.color: sample.colors.cardBorder
            Plugin.AppIcon {
              readonly property string name: sample.names[parent.index]
              anchors.centerIn: parent; width: Style.space(18); height: width
              iconUrl: mockMap.visible && sample.scenario===6 && !Apps.masked(sample.opts,sample.config.rules,name)?sample.iconFor({id:name,icon:name}):""
            }
          }
        }
      }
    }
  }
  Row {
    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: Style.space(9)
    spacing: Style.space(6)
    Press {
      visible: !sample.quickActions
      width: Math.min(Style.space(202),sample.width-Style.space(60))
      text: sample.scenarios[sample.scenario]+"   󰅀"
      onClicked: sample.panel.pick(sample.panel.t("Сценарий","Scenario"),sample.scenarios,sample.scenario,i=>{sample.scenario=i;sample.selected=2})
    }
    Press {
      readonly property bool compact: sample.width<Style.space(435)
      text: !sample.quickActions?"󰐊":compact?"󰓩":sample.panel.t("󰓩  Переход","󰓩  Switch")
      hint: sample.panel.t("Переключить стол в примере","Switch workspace in preview")
      onClicked: sample.play()
    }
    Press {
      visible: sample.quickActions && sample.hasIcons
      text: (sample.extra?"−":"+")+(sample.width<Style.space(435)?"":sample.extra?sample.panel.t("  Закрыть","  Close"):sample.panel.t("  Открыть","  Open"))
      hint: sample.panel.t("Открыть или закрыть окно в примере","Open or close a sample window")
      onClicked: { if (sample.opts.icons==="active") sample.selected=3; sample.extra=!sample.extra }
    }
    Press {
      visible: sample.quickActions && sample.hasIcons && sample.opts.icons==="all"
      text: sample.width<Style.space(435)?"󰁔":sample.panel.t("󰁔  Перенос","󰁔  Move")
      hint: sample.panel.t("Переместить окно в примере","Move a sample window")
      onClicked: sample.move(sample.transferred?2:3)
    }
  }
}
