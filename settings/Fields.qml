import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "." as Local
import "Catalog.js" as C

Column {
  id: page
  required property var panel
  readonly property var store: panel.prefs
  readonly property int tab: panel.page
  readonly property bool searching: tab===8
  readonly property bool overview: tab===11
  readonly property string favorites: store.data.favorites.join(",")
  readonly property var quick: ["style","iconSize","maxIcons","display","hoverMenu","motion"]
  function find() { query.editor.forceActiveFocus(); query.editor.selectAll() }
  function t(a,b) { return panel.t(a,b) }
  readonly property var tips: [
    t("ПКМ — сброс. Нажмите на число для точного ввода.","Right-click to reset. Click a number for precise input."),
    t("Активный и занятые столы всегда доступны. Лимит ширины сначала сокращает число иконок.","Active and occupied slots stay accessible. The width cap reduces icons first."),
    t("Правила меняют иконки на панели. Все окна остаются доступны из карточки.","Rules change bar icons. Every window stays accessible in its card."),
    t("ПКМ по строке открывает действия окна. Приватность также отключает копирование заголовков.","Right-click a row for window actions. Privacy also disables copying titles."),
    t("Shift + ПКМ — настройки. Alt + ПКМ — действия со столом. Перетаскивание ЛКМ зарезервировано панелью.","Shift + right-click: settings. Alt + right-click: actions. Left drag is reserved by the bar."),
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
    visible: !!page.panel.host.overrideName
    text: page.t("Общие настройки. На экране действует: ","Global settings. This display uses: ")+page.panel.host.overrideName
  }
  Local.Input {
    id: query
    visible: page.searching
    width: parent.width
    placeholder: page.t("Название или ключ · например, iconSize","Name or key · e.g. iconSize")
  }
  Local.Press {
    visible: !!page.panel.host.temporaryProfile
    text: page.t("Отключить временный профиль","Clear temporary profile")
    onClicked: page.panel.host.temporary("",null)
  }
  Note {
    visible: page.searching && !query.text
    text: page.t("Поиск по русским и английским названиям и ключам настроек.","Search by Russian or English label, or setting key.")
  }
  Column {
    visible: page.overview && !page.panel.modifiedOnly
    width: parent.width; spacing: Style.space(7)
    Local.Press {
      visible: !page.panel.archive.introduced
      width: parent.width; height: Style.space(38); selected: true
      text: page.t("󰋖   Первое знакомство · 5 коротких шагов   →","󰋖   Get started · 5 quick steps   →")
      onClicked: page.panel.navigate(12)
      onReset: { page.panel.archive.introduced=true; page.panel.archive.persist() }
    }
    Flow {
      width: parent.width; spacing: Style.space(6)
      Local.Press { text: page.t("󰍉  Найти окно","󰍉  Find window"); onClicked: page.panel.launchTool("search") }
      Local.Press { text: page.t("Действия","Actions"); onClicked: page.panel.launchTool("actions") }
      Local.Press { text: page.t("󰆓  Профили","󰆓  Profiles"); onClicked: page.panel.navigate(7) }
      Local.Press { text: page.t("󰋚  Восстановить","󰋚  Restore"); onClicked: page.panel.navigate(13) }
      Local.Press { visible: page.panel.updates.available; text: "↑ "+page.panel.updates.latest; onClicked: page.panel.navigate(9) }
    }
    Note {
      text: page.favorites?page.t("ИЗБРАННОЕ   ·   ПКМ по звезде меняет порядок","FAVORITES   ·   Right-click a star to reorder"):
        page.t("Нажмите звезду рядом с настройкой, чтобы закрепить её здесь.","Star a setting to pin it here.")
    }
    Repeater {
      model: page.overview && page.favorites ? C.rows(page.favorites.split(",")):[]
      Local.Setting { required property var modelData; spec: modelData; panel: page.panel }
    }
    Note { text: page.t("БЫСТРЫЕ НАСТРОЙКИ","QUICK SETTINGS"); font.bold: true }
  }
  Local.Press {
    visible: page.searching && /вернуть|как было|сброс|откат|restore|reset|undo/i.test(query.text)
    text: page.t("Открыть историю и восстановление","History and recovery")
    onClicked: page.panel.navigate(13)
  }
  Local.Press {
    visible: page.panel.modifiedOnly
    text: page.t("Сравнить с: ","Compare with: ")+(page.panel.comparison||"Original")+"  󰅀"
    onClicked: {
      const list=Object.keys(page.store.data.presets)
      page.panel.pick(text,["Original"].concat(list),list.indexOf(page.panel.comparison)+1,i=>page.panel.comparison=list[i-1]||"")
    }
  }
  Repeater {
    id: fields
    model: page.searching ? (query.text.trim() ? C.search(query.text) : []) :
      page.panel.modifiedOnly ? C.fields : page.overview ? C.rows(page.quick.filter(k=>!page.favorites.split(",").includes(k))) : C.sections[page.tab] || []
    Local.Setting {
      required property var modelData
      panel: page.panel; spec: modelData
      visible: page.panel.modifiedOnly ? changed : page.searching || page.overview || C.visible(option,page.panel.opts)
    }
  }
  Note { visible: page.panel.modifiedOnly && !page.panel.changed.length; text: page.t("Совпадает с образцом","Matches reference") }
  Loader {
    width: parent.width
    active: !page.panel.modifiedOnly && ((page.tab===3 && page.panel.opts.privacy!=="full") || (page.tab===2 && C.visible("sort",page.panel.opts) && page.panel.opts.sort==="manual"))
    sourceComponent: Local.Order { panel: page.panel; cards: page.tab===3 }
  }
  Note { visible: page.searching && query.text && !fields.count && !/вернуть|как было|сброс|откат|restore|reset|undo/i.test(query.text); text: page.t("Ничего не найдено","No matches") }
  Local.Press {
    visible: page.tab===14
    text: page.t("+  Правило приложения","+  App rule")
    onClicked: {
      const apps=page.panel.host.applications()
      page.panel.pick(page.t("Приложение","Application"),[page.t("Ввести appId","Enter appId")].concat(apps.map(a=>a.name+" · "+a.id)),-1,i=>{
        if (i===0) page.panel.prompt("appId","",id=>page.rule(id))
        else page.rule(apps[i-1].id)
      })
    }
  }
  Note {
    visible: page.tab===14
    text: page.t("Размещение действует только для новых окон. Закрепление показывает значок на выбранном столе даже после закрытия. Для исключения введите часть заголовка.","Placement affects new windows only. Pinning keeps an icon after closing. Exclude windows by a fragment of their title.")
  }
  Local.Press {
    visible: page.tab===14
    text: page.t("+  Закрепить из каталога","+  Pin from application list")
    onClicked: page.panel.chooseApp(app=>page.panel.chooseTarget(d=>{
      const key=page.panel.host.desktop(app.id)?.startupClass||app.id
      return page.store.entry("rules",key,Object.assign({policy:"normal",icon:""},page.store.data.rules[key]||{},
        {desktop:app.id,pinSlot:d.slot,pinScreen:d.screen}))
    },false))
  }
  function rule(id) {
    const existing=store.data.rules[id]
    return !!existing || store.entry("rules",id,{policy:"normal",icon:""})
  }
  Repeater {
    model: page.tab===14 ? Object.keys(page.store.data.rules) : []
    Flow {
      id: ruleRow
      required property string modelData
      readonly property var rule: page.store.data.rules[modelData] || {}
      readonly property var policies: ["normal","hide","pin"]
      readonly property var labels: page.t(["Обычно","Скрыть","Приоритет"],["Normal","Hide","Prioritize"])
      width: parent.width; spacing: Style.space(6); topPadding: Style.space(8)
      Local.Caption { text: parent.modelData; height: Style.space(32); width: parent.width }
      Local.Press {
        text: parent.labels[parent.policies.indexOf(parent.rule.policy)] || ""
        onClicked: page.panel.pick(parent.modelData,parent.labels,parent.policies.indexOf(parent.rule.policy),
          i=>page.store.entry("rules",parent.modelData,Object.assign({},parent.rule,{policy:parent.policies[i]})))
      }
      Local.Press {
        text: page.t("Приватное","Private"); selected: parent.rule.private===true
        hint: page.t("Скрыть при выборочной приватности","Mask in selective privacy mode")
        onClicked: page.store.entry("rules",parent.modelData,Object.assign({},parent.rule,{private:!parent.rule.private}))
      }
      Local.Press {
        text: parent.rule.icon || page.t("Системная иконка","System icon")
        width: Math.min(implicitWidth,parent.width*0.55)
        onClicked: page.panel.iconsPrompt(parent.rule.icon,icon=>page.store.entry("rules",parent.modelData,Object.assign({},parent.rule,{icon})))
      }
      function edit(v) { return page.store.entry("rules",modelData,Object.assign({},rule,v)) }
      Local.Press {
        text: parent.rule.slot?(parent.rule.screen||page.t("Текущий","Current"))+" → "+parent.rule.slot:page.t("Размещение","Placement")
        onClicked: page.panel.chooseTarget(d=>ruleRow.edit({slot:d?.slot||0,screen:d?.screen||""}),true)
      }
      Local.Press {
        visible: !!parent.rule.slot; selected: !!parent.rule.follow
        text: page.t("Перейти за окном","Follow window")
        onClicked: ruleRow.edit({follow:!ruleRow.rule.follow})
      }
      Local.Press {
        visible: !!parent.rule.slot
        text: parent.rule.except?page.t("Кроме: ","Except: ")+parent.rule.except:page.t("Исключение","Exception")
        width: Math.min(implicitWidth,parent.width)
        onClicked: page.panel.prompt(page.t("Часть заголовка · пусто для сброса","Title contains · clear to reset"),ruleRow.rule.except||"",v=>ruleRow.edit({except:v}))
      }
      Local.Press {
        text: parent.rule.pinSlot?page.t("Закреплено · ","Pinned · ")+parent.rule.pinSlot:page.t("Закрепить","Pin")
        onClicked: page.panel.chooseTarget(d=>{
          if (!d) return ruleRow.edit({pinSlot:0})
          const entry=page.panel.host.entryFor(ruleRow.modelData)
          const save=id=>ruleRow.edit({desktop:id,pinSlot:d.slot,pinScreen:d.screen})
          if (entry) return save(entry.id)
          page.panel.chooseApp(a=>save(a.id))
        },true)
      }
      Local.Press { text: "󰆴"; hint: page.t("Удалить правило","Delete rule"); onClicked: page.store.entry("rules",parent.modelData,null) }
    }
  }
  Local.Press { visible: page.tab===2; text: page.t("Правила и библиотека иконок  →","App rules and icon library  →"); onClicked: page.panel.navigate(14) }
  Local.Press { visible: page.tab===5; text: page.t("󰐊  Проверить анимацию","󰐊  Replay transition"); onClicked: page.panel.preview.play() }
  Column {
    visible: page.tab===10
    width: parent.width; spacing: Style.space(10)
    Note { text: "Bar Workspaces NT  ·  "+page.panel.updates.current+"  ·  specSach\nOmarchy Workspaces  ·  MIT" }
    Note { text: page.t("При открытии настроек — не чаще раза в сутки. Настройки и данные окон не отправляются.","At most once daily on open. No settings or window data are sent.") }
    Note { text: page.t("Ctrl + F    Поиск\nCtrl + Z    Отменить\nCtrl + Shift + Z    Повторить\nCtrl + 1…9    Разделы\nEsc    Закрыть","Ctrl + F    Search\nCtrl + Z    Undo\nCtrl + Shift + Z    Redo\nCtrl + 1…9    Sections\nEsc    Close") }
    Note { text: page.panel.host.configPath; wrapMode: Text.WrapAnywhere }
    Loader {
      width: parent.width; active: page.tab===10
      sourceComponent: Local.Diagnostics { panel: page.panel }
    }
    Local.Press { text: "GitHub  ↗"; onClicked: Qt.openUrlExternally(page.panel.updates.repo) }
    Local.Press {
      text: page.t("Сбросить всё","Reset all")
      onClicked: page.panel.confirm(page.t("Удалить настройки, правила, сценарии, автоматику и свои пресеты?","Remove settings, rules, workflows, automation and saved presets?"),()=>page.panel.reset(true))
    }
  }
}
