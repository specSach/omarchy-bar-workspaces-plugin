import QtQuick
import qs.Commons
import "." as Local
import "../Options.js" as O

Column {
  id: page
  required property var panel
  readonly property var host: panel.host
  readonly property var store: panel.prefs
  readonly property bool automatic: panel.page===16
  readonly property var profiles: Object.keys(store.data.presets)
  readonly property var rules: store.data.automatic
  readonly property var flows: store.data.flows
  readonly property var triggers: ["fullscreen","saver","external","internal","battery","ac"].concat(Object.keys(rules).filter(k=>k.startsWith("app:")))
  property string selected: ""
  readonly property var flow: flows[selected]||null
  function t(a,b) { return panel.t(a,b) }
  function title(key) {
    const labels=t(["Полный экран","Энергосбережение","Внешний экран","Только экран ноутбука","От батареи","От сети"],
                   ["Fullscreen","Power saver","External display","Laptop only","On battery","AC power"])
    return key.startsWith("app:")?key.slice(4):labels[triggers.indexOf(key)]
  }
  function profile(current,action) {
    if (!profiles.length) { panel.navigate(7); return }
    panel.pick(t("Сохранённые профили","Saved profiles"),[t("Без профиля","No profile")].concat(profiles),profiles.indexOf(current)+1,i=>action(profiles[i-1]||""))
  }
  function condition(key) { profile(rules[key],v=>store.entry("automatic",key,v)) }
  function snapshot() {
    const targets=host.screenTargets()
    const apps=[]
    for (const w of host.liveWindows()) {
      const d=targets.find(s=>s.id===w?.workspace?.id)
      const app=w?.wayland?.appId||w?.lastIpcObject?.class
      if (!d || !app || w.wayland?.parent) continue
      const id=host.entryFor(app)?.id
      if (O.launchable(id) && !apps.some(a=>a.id===id)) apps.push({id,screen:d.screen,slot:d.slot})
      if (apps.length>=24) break
    }
    return apps
  }
  function create(capture) {
    panel.prompt(t("Название сценария","Workflow name"),"",name=>{
      if (!O.name(name) || flows[name]) return false
      if (!store.entry("flows",name,{profile:"",apps:capture?snapshot():[]})) return false
      selected=name
      return true
    })
  }
  function update(patch) { return store.entry("flows",selected,Object.assign({},flow,patch)) }
  function job(id,d) {
    const apps=flow.apps.filter(a=>a.id!==id)
    if (d) apps.push({id,screen:d.screen,slot:d.slot})
    return update({apps})
  }
  spacing: Style.space(10)
  component Note: Local.Caption {
    width: parent.width; wrapMode: Text.Wrap
    lineHeight: 1.18; opacity: 0.8
  }
  Note {
    text: page.automatic?
      page.t("Выберите сохранённый профиль для условия. Приоритет: запущенное приложение, полный экран, экономия, дисплей, питание. Когда условие исчезает, возвращается предыдущий режим.",
        "Pick a saved profile for a condition. Priority: running app, fullscreen, power saver, display, power source. When a condition ends the previous mode returns."):
      page.t("Сохраните набор приложений и номера столов. При запуске уже открытое окно переместится на указанный стол. Документы и вкладки не сохраняются.",
        "Save a set of apps and destinations. Running apps reuse an existing window. Documents and tabs are not stored.")
  }
  Local.Press {
    visible: page.automatic && !page.profiles.length
    text: page.t("Сначала сохраните профиль  →","Save a profile first  →")
    onClicked: page.panel.navigate(7)
  }
  Repeater {
    model: page.automatic?page.triggers:[]
    Row {
      required property string modelData
      width: page.width; spacing: 6
      Local.Caption { text: page.title(parent.modelData); width: (parent.width-6)*0.48; height: Style.space(34) }
      Local.Press {
        width: (parent.width-6)*0.52; enabled: !!page.profiles.length
        text: (page.rules[parent.modelData]||page.t("Выключено","Off"))+"   󰅀"
        selected: !!page.rules[parent.modelData]
        onClicked: page.condition(parent.modelData)
        onReset: page.store.entry("automatic",parent.modelData,null)
      }
    }
  }
  Local.Press {
    visible: page.automatic && !!page.profiles.length
    text: page.t("+  Условие для приложения","+  When an app is running")
    onClicked: {
      const apps=page.host.applications()
      page.panel.pick(text,[page.t("Ввести appId","Enter appId")].concat(apps.map(a=>a.name+" · "+a.id)),-1,i=>{
        if (i) page.condition("app:"+apps[i-1].id)
        else page.panel.prompt("appId","",key=>{
          if (!O.name(key) || key.length>124) return false
          page.condition("app:"+key)
        })
      })
    }
  }
  Flow {
    visible: !page.automatic; width: page.width; spacing: 6
    Local.Press { selected: true; text: page.t("+  Создать","+  New"); onClicked: page.create(false) }
    Local.Press { text: page.t("Из открытых окон","From open windows"); onClicked: page.create(true) }
    Repeater {
      model: Object.keys(page.flows)
      Local.Press {
        required property string modelData
        width: Math.min(implicitWidth,page.width)
        text: modelData; selected: page.selected===modelData
        onClicked: page.selected=modelData
      }
    }
  }
  Column {
    visible: !page.automatic && !!page.flow; width: page.width; spacing: Style.space(8)
    Flow {
      width: page.width; spacing: 5
      Local.Press {
        text: page.flow?.profile||page.t("Назначить профиль","Assign profile")
        width: Math.min(implicitWidth,page.width)
        onClicked: page.profile(page.flow.profile,p=>page.update({profile:p}))
      }
      Local.Press {
        text: page.t("+ Приложение","+ App")
        enabled: (page.flow?.apps.length||0)<24
        onClicked: page.panel.chooseApp(a=>page.panel.chooseTarget(d=>page.job(a.id,d),false))
      }
      Local.Press {
        selected: true; text: page.t("󰐊  Запуск","󰐊  Run")
        enabled: !!page.flow?.apps.length || !!page.flow?.profile
        onClicked: page.panel.confirm(page.t("Запустить сценарий и разместить приложения?","Run workflow and arrange apps?"),
          ()=>page.panel.launchTool("workflow:"+page.selected))
      }
      Local.Press {
        text: "󰆴"; hint: page.t("Удалить сценарий","Delete workflow")
        onClicked: page.panel.confirm(page.t("Удалить сценарий?","Delete workflow?"),()=>page.store.entry("flows",page.selected,null))
      }
    }
    Repeater {
      model: page.flow?.apps||[]
      Row {
        required property var modelData
        width: page.width; spacing: 4
        Local.Caption {
          width: (parent.width-50)*0.53; height: Style.space(32)
          text: page.host.desktop(parent.modelData.id)?.name||parent.modelData.id
        }
        Local.Press {
          width: (parent.width-50)*0.47; text: parent.modelData.screen+"  ·  "+parent.modelData.slot+"   󰅀"
          onClicked: page.panel.chooseTarget(d=>page.job(parent.modelData.id,d),false)
        }
        Local.Press { text: "󰅖"; hint: page.t("Убрать","Remove"); onClicked: page.job(parent.modelData.id,null) }
      }
    }
  }
}
