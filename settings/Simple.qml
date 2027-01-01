import QtQuick
import qs.Commons
import "." as Local
import "Catalog.js" as C

Column {
  id: page
  required property var panel
  readonly property var host: panel.host
  function t(a,b) { return panel.t(a,b) }
  Local.Press {
    visible: !!page.host.overrideName
    width: parent.width; alignLeft: true
    text: page.t("На экране действует профиль: ","Display profile: ")+page.host.overrideName+"   →"
    onClicked: {
      if (page.host.temporaryProfile) page.panel.launchTool("profiles")
      else page.panel.modeSection(page.host.autoName?16:6)
    }
  }
  Repeater {
    model: [C.simpleKeys.slice(0,4),C.simpleKeys.slice(4)]
    Column {
      required property var modelData
      required property int index
      width: page.width
      Rectangle { visible: parent.index===1; width: parent.width; height: 1; color: Util.alpha(page.panel.ink,0.09) }
      Local.Caption {
        width: parent.width; height: Style.space(32)
        color: page.panel.accent; font.bold: true
        text: parent.index?page.t("Поведение","Behavior"):page.t("Оформление","Appearance")
      }
      Local.Press {
        visible: parent.index===1 && page.panel.opts.privacy==="full"
        text: page.t("Карточки скрыты настройками приватности  →","Cards hidden by privacy settings  →")
        width: parent.width; alignLeft: true
        onClicked: page.panel.modeSection(3)
      }
      Repeater {
        model: C.rows(parent.modelData)
        Local.Setting {
          required property var modelData
          panel: page.panel; spec: modelData; visible: C.visible(option,page.panel.opts)
        }
      }
    }
  }
}
