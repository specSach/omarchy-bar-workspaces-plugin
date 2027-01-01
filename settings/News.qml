import QtQuick
import qs.Commons
import qs.Commons as Commons
import "." as Local

Column {
  id: page
  required property var panel
  readonly property var news: panel.updates
  property string expanded: news.latest
  function t(a,b) { return panel.t(a,b) }
  spacing: Style.space(10)
  Component.onCompleted: if (news.unread) news.read()
  Connections {
    target: page.news
    function onLatestChanged() { page.expanded=page.news.latest; page.news.read() }
  }
  Local.Caption {
    width: parent.width; wrapMode: Text.Wrap
    text: page.t("Установлена ","Installed ")+page.news.current+
      (page.news.available?page.t("   ·   Доступна ","   ·   Available ")+page.news.latest:"")
    color: page.panel.accent; font.bold: true
  }
  Local.Caption {
    width: parent.width; wrapMode: Text.Wrap; opacity: 0.75
    text: (page.news.error==="edited"?page.t("Для обновления нужна чистая Git-установка на main. ","A clean Git install on main is required. "):
      page.news.error==="failed"?page.t("Не удалось обновить плагин. ","Update failed. "):
      page.news.error?page.t("Ошибка проверки. Показана сохранённая история. ","Check failed. Showing saved history. "):"")+
      (page.news.checked?page.t("Проверено: ","Checked: ")+new Date(page.news.checked).toLocaleString(Qt.locale(Commons.I18n.formatLocale),Locale.ShortFormat):
        page.t("Локальная история изменений","Local release history"))
  }
  Flow {
    width: parent.width; spacing: Style.space(6)
    Local.Press {
      selected: true; enabled: !page.news.busy
      text: page.news.busy?page.t("Подождите…","Working…"):page.t("Проверить","Check now")
      onClicked: page.news.check()
    }
    Local.Press { text: "GitHub Releases ↗"; onClicked: Qt.openUrlExternally(page.news.repo+"/releases") }
    Local.Press {
      visible: page.news.available; enabled: !page.news.busy && !page.panel.prefs.saving && !page.panel.prefs.error
      text: page.t("Обновить","Update")
      onClicked: page.panel.confirm(page.t("Установить релиз и перезапустить оболочку? Резервная копия сохранится.","Install release and restart the shell? A backup will be kept."),()=>page.news.install())
    }
    Local.Press { visible: page.news.available && page.news.ignored!==page.news.latest; text: page.t("Пропустить","Skip"); onClicked: page.news.skip() }
  }
  Repeater {
    model: page.news.entries
    Rectangle {
      id: entry
      required property var modelData
      readonly property bool open: page.expanded===modelData.version
      width: parent.width; height: details.height+Style.space(12)
      color: Util.alpha(page.panel.ink,0.043); radius: Style.space(10)
      Column {
        id: details
        x: Style.space(8); y: Style.space(6); width: parent.width-2*x; spacing: Style.space(7)
        Local.Press {
          alignLeft: true; width: parent.width; subtle: true
          text: (entry.open?"󰅀  ":"󰅂  ")+"v"+entry.modelData.version+
            (entry.modelData.version===page.news.current?page.t("    Установлена","    Installed"):page.news.newer(entry.modelData.version,page.news.current)?"    NEW":"")
          onClicked: page.expanded=entry.open?"":entry.modelData.version
        }
        Repeater {
          model: entry.open?page.t(entry.modelData.ru,entry.modelData.en):[]
          Local.Caption {
            required property string modelData
            width: parent.width; leftPadding: Style.space(12); rightPadding: leftPadding
            wrapMode: Text.Wrap; lineHeight: 1.24; bottomPadding: Style.space(5)
            text: "•  "+modelData
          }
        }
      }
    }
  }
}
