import QtQuick
import Quickshell
import qs.Commons
import "." as Local
import "Catalog.js" as C

Column {
  id: page
  required property var panel
  readonly property var store: panel.prefs
  readonly property var names: Object.keys(store.data.presets)
  readonly property bool monitors: panel.page===6
  function t(a,b) { return panel.t(a,b) }
  function save(values,old) {
    panel.prompt(t("Название пресета","Preset name"),old || "",name=>store.preset(name,values,old))
  }
  spacing: Style.space(10)
  component Note: Local.Caption {
    width: parent.width; wrapMode: Text.Wrap
    opacity: 0.75
  }
  Note {
    text: page.monitors ? page.t("Назначьте сохранённый пресет выходу. Общий профиль применяется по умолчанию.","Assign a saved preset to an output. Other displays use global settings.") :
      page.t("Пресеты меняют общий профиль. Отменить применение можно через Ctrl + Z.","Presets replace the global profile. Press Ctrl + Z to undo.")
  }
  Flow {
    width: parent.width; spacing: Style.space(6)
    Local.Press { selected: true; text: page.t("+  Сохранить текущий","+  Save current"); onClicked: page.save(page.panel.profile()) }
    Local.Press {
      visible: !page.monitors; text: page.t("Экспорт","Export")
      onClicked: page.panel.confirm(page.t("Записать текущий профиль в .preset.json?","Write current profile to .preset.json?"),()=>page.store.exportFile(page.panel.profile()))
    }
    Local.Press {
      visible: !page.monitors; text: page.t("Импорт","Import")
      onClicked: {
        const values=page.store.importFile()
        if (values) page.panel.confirm(page.t("Применить профиль из файла?","Apply profile from file?"),()=>page.panel.use(values))
      }
    }
  }
  Note {
    visible: !page.monitors; wrapMode: Text.WrapAnywhere
    text: (page.store.notice==="invalid"?page.t("Ошибка файла · ","Invalid file · "):page.store.notice==="export"?"✓  ":"")+page.panel.host.configPath.replace(/\.json$/,".preset.json")
  }
  Repeater {
    model: page.monitors ? Array.from(new Set(Quickshell.screens.map(s=>s.name).concat(Object.keys(page.store.data.screens)))) : []
    Local.Press {
      required property string modelData
      readonly property string current: page.store.data.screens[modelData] || ""
      readonly property string globalName: page.t("Общий профиль","Global profile")
      text: modelData+"    ·    "+(current || globalName)+"    󰅀"
      width: parent.width; alignLeft: true; height: Style.space(44)
      onClicked: page.panel.pick(modelData,[globalName].concat(page.names),page.names.indexOf(current)+1,
        i=>page.store.entry("screens",modelData,page.names[i-1]))
    }
  }
  Repeater {
    model: page.monitors ? [] : page.names
    Row {
      id: saved
      required property string modelData
      width: parent.width; spacing: Style.space(6)
      readonly property var values: page.store.data.presets[modelData]
      Local.Press { text: saved.modelData; width: parent.width-more.width-parent.spacing; alignLeft: true; onClicked: page.panel.use(saved.values) }
      Local.Press {
        id: more
        text: "•••"
        onClicked: page.panel.pick(saved.modelData,page.t(["Обновить из текущего","Переименовать","Создать копию","Удалить"],["Overwrite with current","Rename","Duplicate","Delete"]),-1,i=>{
          if (i===0) page.store.preset(saved.modelData,page.panel.profile(),saved.modelData)
          if (i===1) page.save(saved.values,saved.modelData)
          if (i===2) page.save(saved.values)
          if (i===3) page.store.preset(saved.modelData,null,saved.modelData)
        })
      }
    }
  }
  Flow {
    width: parent.width; spacing: Style.space(8)
    Repeater {
      model: page.monitors ? [] : C.presets
      Local.Press {
        required property var modelData
        width: parent.width>Style.space(510) ? (parent.width-parent.spacing)/2 : parent.width
        height: Style.space(74)
        onClicked: page.panel.use(modelData[3])
        Column {
          anchors.verticalCenter: parent.verticalCenter; x: Style.space(13); width: parent.width-2*x
          spacing: Style.space(4)
          Local.Caption { text: parent.parent.modelData[0]; font.bold: true; color: page.panel.accent }
          Note { text: page.t(parent.parent.modelData[1],parent.parent.modelData[2]); maximumLineCount: 2 }
        }
      }
    }
  }
}
