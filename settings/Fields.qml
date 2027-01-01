import QtQuick
import qs.Commons
import "." as Local
import "Catalog.js" as C

Column {
  id: page
  required property var panel
  readonly property var store: panel.prefs
  readonly property int tab: panel.page
  readonly property bool searching: tab===8
  function find() { query.editor.forceActiveFocus(); query.editor.selectAll() }
  function t(a,b) { return panel.t(a,b) }
  readonly property var tips: [
    t("ПКМ — сброс. Нажмите на число для точного ввода.","Right-click to reset. Click a number for precise input."),
    t("Активный и занятые столы всегда доступны. Лимит ширины сначала сокращает число иконок.","Active and occupied slots stay accessible. The width cap reduces icons first."),
    t("Правила меняют иконки на панели. Все окна остаются доступны из карточки.","Rules change bar icons. Every window stays accessible in its card."),
    t("ПКМ по строке открывает действия окна. Приватность также отключает копирование заголовков.","Right-click a row for window actions. Privacy also disables copying titles."),
    t("Shift + ПКМ по номеру открывает настройки. Перетаскивание ЛКМ зарезервировано панелью.","Shift + right-click a number for settings. Left drag is reserved by the bar."),
    t("Ctrl + P повторяет переход. Системное отключение анимаций имеет приоритет.","Ctrl + P replays the transition. System reduced motion always takes priority.")
  ]
  component Note: Local.Caption {
    width: parent.width; wrapMode: Text.Wrap; opacity: 0.72
    topPadding: Style.space(5); bottomPadding: Style.space(9)
  }
  Note {
    visible: page.tab<6
    text: page.tips[page.tab] || ""
  }
  Note {
    visible: !!page.store.data.screens[page.panel.host.monitorName]
    text: page.t("Редактируется общий профиль. На этом мониторе назначен: ","Editing global defaults. This monitor uses: ")+(page.store.data.screens[page.panel.host.monitorName]||"")
  }
  Local.Input {
    id: query
    visible: page.searching
    width: parent.width
    placeholder: page.t("Название или ключ · например, iconSize","Name or key · e.g. iconSize")
  }
  Note {
    visible: page.searching && !query.text
    text: page.t("Поиск по русским и английским названиям и ключам настроек.","Search by Russian or English label, or setting key.")
  }
  Repeater {
    id: fields
    model: page.searching ? (query.text.trim() ? [].concat(...C.sections).filter(s=>s.slice(0,3).join(" ").toLowerCase().includes(query.text.trim().toLowerCase())) : []) : C.sections[page.tab] || []
    Local.Setting {
      required property var modelData
      panel: page.panel; spec: modelData
      visible: page.searching || C.visible(option,page.panel.opts)
    }
  }
  Note { visible: page.searching && query.text && !fields.count; text: page.t("Ничего не найдено","No matches") }
  Local.Press {
    visible: page.tab===2
    text: page.t("+  Правило приложения","+  App rule")
    onClicked: {
      const apps=page.panel.host.applications()
      page.panel.pick(page.t("Приложение","Application"),[page.t("Ввести appId","Enter appId")].concat(apps.map(a=>a.name+" · "+a.id)),-1,i=>{
        if (i===0) page.panel.prompt("appId","",id=>page.rule(id))
        else page.rule(apps[i-1].id)
      })
    }
  }
  function rule(id) {
    const existing=store.data.rules[id]
    return !!existing || store.entry("rules",id,{policy:"normal",icon:""})
  }
  Repeater {
    model: page.tab===2 ? Object.keys(page.store.data.rules) : []
    Flow {
      required property string modelData
      readonly property var rule: page.store.data.rules[modelData] || {}
      readonly property var policies: ["normal","hide","pin"]
      readonly property var labels: page.t(["Обычно","Скрыть","Приоритет"],["Normal","Hide","Prioritize"])
      width: parent.width; spacing: Style.space(6); topPadding: Style.space(8)
      Local.Caption { text: parent.modelData; height: Style.space(32); width: parent.width }
      Local.Press {
        text: parent.labels[parent.policies.indexOf(parent.rule.policy)] || ""
        onClicked: page.panel.pick(parent.modelData,parent.labels,parent.policies.indexOf(parent.rule.policy),
          i=>page.store.entry("rules",parent.modelData,{policy:parent.policies[i],icon:parent.rule.icon}))
      }
      Local.Press {
        text: parent.rule.icon || page.t("Системная иконка","System icon")
        width: Math.min(implicitWidth,parent.width*0.55)
        onClicked: page.panel.prompt(page.t("Имя иконки темы · пусто для сброса","Theme icon name · clear to reset"),parent.rule.icon,
          icon=>page.store.entry("rules",parent.modelData,{policy:parent.rule.policy,icon}))
      }
      Local.Press { text: "󰆴"; onClicked: page.store.entry("rules",parent.modelData,null) }
    }
  }
  Local.Press { visible: page.tab===5; text: page.t("󰐊  Проверить анимацию","󰐊  Replay transition"); onClicked: page.panel.preview.play() }
  Column {
    visible: page.tab===10
    width: parent.width; spacing: Style.space(10)
    Note { text: "Bar Workspaces NT  ·  "+page.panel.updates.current+"  ·  specSach\nOmarchy Workspaces  ·  MIT" }
    Note { text: page.t("При открытии настроек — не чаще раза в сутки. Настройки и данные окон не отправляются.","At most once daily on open. No settings or window data are sent.") }
    Note { text: page.t("Ctrl + F    Поиск\nCtrl + Z    Отменить\nCtrl + Shift + Z    Повторить\nCtrl + 1…9    Разделы\nEsc    Закрыть","Ctrl + F    Search\nCtrl + Z    Undo\nCtrl + Shift + Z    Redo\nCtrl + 1…9    Sections\nEsc    Close") }
    Note { text: page.panel.host.configPath; wrapMode: Text.WrapAnywhere }
    Local.Press { text: "GitHub  ↗"; onClicked: Qt.openUrlExternally(page.panel.updates.repo) }
    Local.Press {
      text: page.t("Сбросить всё","Reset all")
      onClicked: page.panel.confirm(page.t("Удалить настройки, правила и свои пресеты?","Remove all settings, rules and saved presets?"),()=>page.panel.reset(true))
    }
  }
}
