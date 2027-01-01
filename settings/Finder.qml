import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../WorkspaceModel.js" as Apps
import "Catalog.js" as C
import "." as Local

Item {
  id: root
  required property var host
  required property int workspaceId
  required property string mode
  required property var subject
  readonly property var opts: host.opts
  readonly property var targets: host.screenTargets()
  property string output: ""
  property var plan: []
  property string description: ""
  property string feedback: ""
  readonly property var screens: Array.from(new Set(targets.map(d=>d.screen)))
  function t(a,b) { return opts.language==="ru"?a:b }
  function label(d) { return d.screen+"   ·   "+t("Стол ","Workspace ")+(d.slot===10 && !opts.ten?0:d.slot) }
  function desk(id) {
    const d=targets.find(s=>s.id===id)
    return d?label(d):"#"+id
  }
  readonly property string title: ({
    search:t("Найти окно","Find a window"),profiles:t("Профиль до перезапуска оболочки","Profile until shell restart"),
    actions:desk(workspaceId),move:t("Перенести окно","Move window"),all:t("Перенести все окна","Move all windows"),
    swap:t("Обменять содержимое","Swap windows"),launch:t("Запустить здесь","Launch here"),
    confirm:description,layout:t("Режим активного стола","Active workspace layout")
  })[mode]||"Workspaces"
  function row(text,cmd,value) { return {text,cmd,value} }
  function windows() {
    if (opts.privacy==="full") return []
    const result=[]
    for (const w of host.liveWindows()) {
      const id=w?.workspace?.id
      if (!id || id<0 || (workspaceId && id!==workspaceId) || w.wayland?.parent) continue
      if (output && !targets.some(d=>d.screen===output && d.id===id)) continue
      const app=w.wayland?.appId||w.lastIpcObject?.class||""
      const owner=host.privacyFor(w)
      if (owner.privacy==="full") continue
      const hidden=Apps.masked(opts,host.config.rules,app)||Apps.masked(owner,host.config.rules,app)
      const name=hidden?t("Окно","Window"):(app && host.entryFor(app)?.name)||app||"◇"
      const title=!hidden && Apps.titles(opts) && Apps.titles(owner)?String(w.title||"").replace(/\s+/g," ").slice(0,512):""
      result.push(row(desk(id)+"    "+name+(title?"   ·   "+title:""),"focus",w))
    }
    return result
  }
  function actions() {
    const items=[row(t("Найти окно на этом столе","Find a window here"),"search"),
                 row(t("Найти на всех экранах","Search all displays"),"global")]
    if (subject && subject.workspace?.id!==workspaceId) items.push(row(t("Перенести активное окно сюда","Bring focused window here"),"bring"))
    if (host.windowsAt(workspaceId).length) {
      items.push(row(t("Перенести все окна на стол или экран","Move all to workspace or display"),"all"),
                 row(t("Обменять окна с другим столом","Swap windows with workspace"),"swap"))
    }
    if (host.previousMoves.length) items.push(row(t("Отменить перенос","Undo move")+"  ·  "+host.previousMoves.length,"undo"))
    if (host.monitor?.focused && workspaceId===host.activeWorkspaceId()) items.push(row(t("Режим расположения","Layout"),"layout"))
    else items.push(row(t("Перейти на этот стол","Switch to this workspace"),"switch"))
    return items.concat([row(t("Запустить приложение здесь","Launch application here"),"launch"),
      row(t("Быстрые профили","Quick profiles"),"profiles"),row(t("Настройки","Settings"),"settings")])
  }
  readonly property var choices: {
    switch (mode) {
      case "search": return windows()
      case "actions": return actions()
      case "confirm": return [row(t("Отмена","Cancel"),"cancel"),row(t("Подтвердить","Confirm")+"  ·  "+plan.length,"apply")]
      case "layout": return [row("tiling","set","dwindle"),row("floating","set","floating"),row("scrolling","set","scrolling")]
      case "profiles": return [row(t("Вернуть сохранённые настройки","Restore saved settings"),"profile",null)]
        .concat(C.presets.map(p=>row(p[0]+"   ·   "+t(p[1],p[2]),"profile",p)),
                Object.keys(host.config.presets).map(n=>row("★   "+n,"profile",[n,"","",host.config.presets[n]])))
      case "launch": return host.installedApps().map(app=>row(app.name+"    "+app.id,"start",app.id))
      default: return targets.filter(d=>d.id!==(mode==="move"?subject?.workspace?.id:workspaceId)).map(d=>row(label(d),"target",d.id))
    }
  }
  readonly property var matches: {
    const words=query.text.trim().toLowerCase().split(/\s+/)
    return choices.filter(r=>words.every(s=>r.text.toLowerCase().includes(s)))
  }
  function change(next) {
    mode=next
    query.text=""
    feedback=""
    list.currentIndex=0
    query.editor.forceActiveFocus()
  }
  function back() {
    if (["confirm","swap","all","launch","layout"].includes(mode)) change("actions")
    else if (mode==="move" && !workspaceId) change("search")
    else host.endSearch()
  }
  function moveSelected(i) {
    const item=matches[i]
    if (item?.cmd==="focus") { subject=item.value; change("move") }
  }
  function prepare(target) {
    if (mode==="move") {
      host.movePlan([{win:subject,from:subject?.workspace?.id,to:target}],false,false)
      host.endSearch()
      return
    }
    const steps=host.windowsAt(workspaceId).map(win=>({win,from:workspaceId,to:target}))
    if (mode==="swap") for (const win of host.windowsAt(target)) steps.push({win,from:target,to:workspaceId})
    plan=steps.filter(s=>s.win && !s.win.lastIpcObject?.pinned && !s.win.wayland?.parent)
    description=desk(workspaceId)+(mode==="swap"?"  ↔  ":"  →  ")+desk(target)
    change("confirm")
  }
  function choose(i) {
    const item=matches[i]
    if (!item || host.locked) return
    const v=item.value
    switch (item.cmd) {
      case "target": prepare(v); return
      case "global": output=""; workspaceId=0; change("search"); return
      case "focus": host.activate(v); break
      case "apply": {
        const n=host.movePlan(plan,false,false)
        change("actions")
        feedback=t("Отправлено: ","Requested: ")+n+" / "+plan.length
        return
      }
      case "undo": host.movePlan(host.previousMoves,true,false); break
      case "bring": host.movePlan([{win:subject,from:subject?.workspace?.id,to:workspaceId}],false,false); break
      case "cancel": back(); return
      case "set": host.setLayout(workspaceId,v); break
      case "switch": host.focusWorkspace(workspaceId); break
      case "settings": { const b=host; b.endSearch(); b.openSettings(); return }
      case "profile": host.temporary(v?v[0]:"",v?v[3]:null); break
      case "start": host.launchHere(v,workspaceId); break
      default: change(item.cmd); return
    }
    host.endSearch()
  }
  PanelWindow {
    screen: root.host.QsWindow.window.screen
    anchors { left: true; right: true; top: true; bottom: true }
    color: Util.alpha(Commons.Color.background,0.44)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omarchy-workspaces-actions"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    MouseArea { anchors.fill: parent; onClicked: root.host.endSearch() }
    Rectangle {
      anchors.centerIn: parent
      width: Math.min(parent.width-24,Style.space(596))
      height: Math.min(parent.height-24,Style.space(root.mode==="confirm"?210:486))
      radius: Style.space(14)
      color: Commons.Color.popups.background; border.color: Commons.Color.popups.border
      MouseArea { anchors.fill: parent }
      Keys.onEscapePressed: root.back()
      Keys.onUpPressed: list.decrementCurrentIndex()
      Keys.onDownPressed: list.incrementCurrentIndex()
      Local.Caption {
        id: heading
        x: Style.space(18); y: x; width: parent.width-2*x; text: root.title; font.bold: true
      }
      Row {
        id: line
        anchors.top: heading.bottom; anchors.topMargin: Style.space(12)
        x: heading.x; width: heading.width; spacing: 5
        Local.Input {
          id: query
          width: parent.width-(filter.visible?filter.width+slot.width+10:0)
          placeholder: root.t("Поиск…","Search…")
          editor.readOnly: root.mode==="confirm"
          editor.onTextChanged: list.currentIndex=0
          Component.onCompleted: editor.forceActiveFocus()
          onAccepted: root.choose(list.currentIndex)
          Keys.onPressed: e=>{
            if (e.key===Qt.Key_M && (e.modifiers&Qt.ControlModifier)) { root.moveSelected(list.currentIndex); e.accepted=true }
          }
        }
        Local.Press {
          id: filter
          visible: root.mode==="search"
          width: Math.min(implicitWidth,line.width*0.28)
          text: (root.output||root.t("Все экраны","Displays"))+"  󰅀"
          onClicked: { root.output=root.screens[root.screens.indexOf(root.output)+1]||""; root.workspaceId=0 }
        }
        Local.Press {
          id: slot
          visible: filter.visible; text: root.workspaceId?"#"+root.workspaceId:root.t("Столы","Desks")
          onClicked: {
            const ids=root.targets.filter(d=>(!root.output || root.output===d.screen) && root.host.windowsAt(d.id).length).map(d=>d.id)
            root.workspaceId=ids[ids.indexOf(root.workspaceId)+1]||0
          }
        }
      }
      ListView {
        id: list
        anchors.top: line.bottom; anchors.bottom: footer.top; anchors.margins: Style.space(10)
        x: heading.x; width: heading.width; clip: true; boundsBehavior: Flickable.StopAtBounds
        model: root.matches
        currentIndex: 0
        delegate: Row {
          required property int index
          required property var modelData
          width: list.width; height: Style.space(37)
          Local.Press {
            alignLeft: true; width: parent.width-move.width; subtle: true
            selected: list.currentIndex===parent.index; text: parent.modelData.text
            onClicked: root.choose(parent.index)
          }
          Local.Press {
            id: move
            visible: root.mode==="search"; width: visible?Style.space(38):0
            text: "󰁔"; hint: root.t("Перенести","Move"); onClicked: root.moveSelected(parent.index)
          }
        }
        Local.Caption {
          anchors.centerIn: parent; visible: !list.count
          text: root.opts.privacy==="full"?root.t("Включена приватность","Privacy enabled"):root.t("Ничего не найдено","No matches")
        }
      }
      Local.Caption {
        id: footer
        x: heading.x; width: heading.width; anchors.bottom: parent.bottom; height: Style.space(40); opacity: 0.72
        text: root.feedback || root.t("↑↓ Выбор   Enter Открыть   Esc Назад","↑↓ Select   Enter Open   Esc Back")+(root.mode==="search"?root.t("   Ctrl+M Перенести","   Ctrl+M Move"):"")
      }
    }
  }
}
