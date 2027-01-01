import QtQuick
import qs.Commons
import "." as Local

Column {
  id: page
  required property var panel
  required property bool cards
  readonly property var labels: ({
    heading:panel.t("Заголовок","Header"),windows:panel.t("Список окон","Window list"),
    map:panel.t("Карта","Map"),actions:panel.t("Быстрые действия","Actions"),hint:panel.t("Подсказки","Hints")
  })
  readonly property var ids: cards?panel.prefs.data.parts:Array.from(new Set(panel.prefs.data.order.concat(panel.host.applications().map(a=>a.id))))
  spacing: Style.space(4)
  function move(i,delta) {
    const items=ids.slice()
    items.splice(i+delta,0,items.splice(i,1)[0])
    panel.prefs.patch(cards?{parts:items}:{order:items.slice(0,128)})
  }
  Local.Caption {
    width: parent.width; topPadding: Style.space(12); bottomPadding: Style.space(6)
    text: page.cards?page.panel.t("Порядок блоков карточки","Card section order"):page.panel.t("Порядок приложений","Application order")
    font.bold: true; color: page.panel.accent
  }
  Repeater {
    model: page.ids
    Row {
      required property int index
      required property string modelData
      width: page.width; spacing: 4
      Local.Caption { width: page.width-Style.space(86); height: Style.space(32); text: page.cards?page.labels[parent.modelData]:parent.modelData }
      Local.Press { text: "↑"; hint: page.panel.t("Выше","Up"); enabled: parent.index>0; onClicked: page.move(parent.index,-1) }
      Local.Press { text: "↓"; hint: page.panel.t("Ниже","Down"); enabled: parent.index<page.ids.length-1; onClicked: page.move(parent.index,1) }
    }
  }
}
