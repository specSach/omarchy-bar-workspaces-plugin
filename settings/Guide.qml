import QtQuick
import qs.Commons
import qs.Commons as Commons
import "." as Local
import "../Options.js" as O
import "Catalog.js" as C

Column {
  id: page
  required property var panel
  readonly property var history: panel.archive
  readonly property bool learning: panel.page===12
  readonly property int step: panel.lesson
  readonly property var lessons: [
    [0,"Переход между столами","Switch workspaces","Нажмите на номер в примере. Меняется только предпросмотр. На панели ЛКМ по активному номеру по умолчанию меняет раскладку окон.","Click a number above to try switching. On the bar, clicking the active number cycles layouts by default."],
    [2,"Окна одного приложения","Multiple windows","Нажмите на иконку на панели несколько раз, чтобы перебрать окна. ПКМ откроет полный список.","Click a bar icon repeatedly to cycle windows. Right-click for the full list."],
    [4,"Перенос окна","Move a window","Зажмите ПКМ на значке Telegram в примере и перетащите на другой стол. На панели отпустите вне номера для отмены.","Right-drag the Telegram icon to another workspace in the example. On the bar, release outside the strip to cancel."],
    [6,"Карточка окон","Window card","Наведите на стол и выберите окно. Меню строки позволяет перенести конкретное окно. В режиме приватности заголовки скрыты.","Hover a workspace and choose a window. Row actions move that specific window. Privacy hides titles."],
    [1,"Настройте под себя","Make it yours","Основной режим содержит семь параметров. В расширенном звезда закрепляет настройку в «Профили → Обзор». ПКМ сбрасывает значение. Ctrl + Z отменяет изменение.","Simple has seven essentials. In Advanced, star settings to pin them to Profiles → Overview. Right-click to reset. Ctrl + Z undoes changes."]
  ]
  function show(i) { panel.lesson=i; panel.preview.scenario=lessons[i][0]; panel.preview.selected=2 }
  function value(spec,v) {
    if (typeof v==="boolean") return v?panel.t("Вкл.","On"):panel.t("Выкл.","Off")
    if (O.enums[spec[0]]) return panel.t(spec[3],spec[4]).split("|")[O.enums[spec[0]].indexOf(v)]
    return v===""?panel.t("Авто","Auto"):v
  }
  function compare(data) {
    const ref=O.resolve(panel.host.settings,data,"")
    const changes=C.fields.filter(f=>ref[f[0]]!==panel.opts[f[0]]).map(f=>
      panel.t(f[1],f[2])+": "+value(f,panel.opts[f[0]])+" → "+value(f,ref[f[0]]))
    if (ref.language!==panel.opts.language) changes.push(panel.t("Язык: ","Language: ")+ref.language.toUpperCase())
    const labels={
      presets:["Мои пресеты","My presets"],screens:["Мониторы","Monitors"],rules:["Правила приложений","Application rules"],
      favorites:["Избранное","Favorites"],swatches:["Цвета","Swatches"],favoriteIcons:["Избранные иконки","Favorite icons"],
      parts:["Порядок блоков карточки","Card section order"],order:["Порядок иконок","Icon order"],
      automatic:["Автоматика","Automation"],flows:["Сценарии","Workflows"]
    }
    for (const k in labels) if (JSON.stringify(data[k])!==JSON.stringify(panel.prefs.data[k]))
      changes.push(panel.t(labels[k][0],labels[k][1]))
    return changes.join("\n")||panel.t("Без изменений","No changes")
  }
  spacing: Style.space(10)
  Column {
    visible: page.learning; width: parent.width; spacing: Style.space(14)
    Local.Caption {
      width: parent.width; font.bold: true; color: page.panel.accent
      text: (page.step+1)+" / 5    "+page.lessons[page.step][page.panel.ru?1:2]
    }
    Local.Caption { width: parent.width; wrapMode: Text.Wrap; lineHeight: 1.3; text: page.lessons[page.step][page.panel.ru?3:4] }
    Local.Caption {
      visible: page.step===1 || page.step===2
      text: page.step===1?page.panel.t("Окно ","Window ")+(page.panel.preview.windowIndex+1)+" / 3":
        page.panel.t("Значок Telegram на столе ","Telegram icon on workspace ")+page.panel.preview.movedTo
    }
    Flow {
      width: parent.width; spacing: Style.space(6)
      Local.Press { text: page.panel.t("Назад","Back"); enabled: page.step>0; onClicked: page.show(page.step-1) }
      Local.Press { text: page.panel.t("Пример","Replay"); onClicked: page.panel.preview.play() }
      Local.Press {
        selected: true
        text: page.step===4?page.panel.t("Готово","Done"):page.panel.t("Далее →","Next →")
        onClicked: page.step===4?page.panel.mode(page.history.advanced):page.show(page.step+1)
      }
      Local.Press { visible: page.step<4; subtle: true; text: page.panel.t("Пропустить","Skip"); onClicked: page.panel.mode(page.history.advanced) }
    }
    Local.Setting { spec: C.rows(["hints"])[0]; panel: page.panel }
    Local.Caption { width: parent.width; wrapMode: Text.Wrap; opacity: 0.75; text: page.panel.t("Shift + ПКМ — настройки    Ctrl + F — поиск    Ctrl + P — пример","Shift + right-click: settings    Ctrl + F: search    Ctrl + P: replay") }
  }
  Local.Press {
    visible: !page.learning
    text: page.panel.t("+  Создать точку восстановления","+  Save snapshot")
    onClicked: page.history.save(page.panel.prefs.data,true)
  }
  Local.Caption {
    visible: !page.learning
    width: parent.width; wrapMode: Text.Wrap
    text: page.panel.t("До 20 последних копий. Выберите запись для сравнения и предпросмотра.","Up to 20 snapshots. Select one to compare and preview.")
  }
  Column {
    visible: !!page.panel.reviewing; width: parent.width; spacing: Style.space(6)
    Flow {
      width: parent.width; spacing: Style.space(6)
      Local.Press {
        text: page.panel.t("Восстановить","Restore"); selected: true
        onClicked: page.panel.confirm(page.panel.t("Восстановить настройки, правила, сценарии и автоматику?","Restore settings, rules, workflows and automation?"),()=>{
          if (page.panel.prefs.apply(page.panel.reviewing)) page.panel.reviewing=null
        })
      }
      Local.Press { text: page.panel.t("Отмена","Cancel"); onClicked: page.panel.reviewing=null }
    }
    Local.Caption { width: parent.width; wrapMode: Text.Wrap; text: page.panel.reviewing?page.compare(page.panel.reviewing):"" }
  }
  Repeater {
    model: page.learning?[]:page.history.entries
    Local.Press {
      required property var modelData
      width: parent.width; alignLeft: true
      text: (modelData.manual?"󰆓   ":"󰋚   ")+new Date(modelData.time).toLocaleString(Qt.locale(Commons.I18n.formatLocale),Locale.ShortFormat)+
        (modelData.manual?page.panel.t("  ·  Вручную","  ·  Manual"):"")
      onClicked: { page.panel.reviewing=O.parse(modelData.snapshot); page.panel.scrollTop() }
    }
  }
}
