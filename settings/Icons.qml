import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "." as Local
import ".." as Plugin

Local.Picker {
  id: picker
  title: panel.t("Библиотека иконок","Icon library")
  property int tab: 0
  property var themed: []
  readonly property var system: Array.from(new Set(DesktopEntries.applications.values.map(a=>a.icon).filter(v=>v && /^[\w.+-]{1,128}$/.test(v)))).sort()
  valid: /^[\w.+-]{0,128}$/.test(chosen)
  property Process scan: Process {
    command: ["find",Commons.Color.stateHome+"/omarchy/current/icons","-maxdepth","1","-name","*.svg","-printf","%f\\n"]
    running: true
    stdout: StdioCollector { onStreamFinished: picker.themed=text.split("\n").filter(n=>/^[\w.+-]{1,128}\.svg$/.test(n)).map(n=>n.slice(0,-4)).sort() }
  }
  Column {
    anchors.fill: parent; spacing: Style.space(8)
    Local.Input {
      id: filter
      width: parent.width; placeholder: picker.panel.t("Поиск по имени","Search by name")
    }
    Row {
      spacing: Style.space(5)
      Repeater {
        model: picker.panel.t(["Системные","Omarchy","Избранное"],["System","Omarchy","Favorites"])
        Local.Press {
          required property int index
          required property string modelData
          text: modelData; selected: index===picker.tab; onClicked: picker.tab=index
        }
      }
    }
    GridView {
      width: parent.width; height: Math.max(50,parent.height-Style.space(126))
      cellWidth: width/Math.max(1,Math.floor(width/Style.space(74))); cellHeight: Style.space(66)
      clip: true; boundsBehavior: Flickable.StopAtBounds; reuseItems: true
      model: [picker.system,picker.themed,picker.panel.prefs.data.favoriteIcons][picker.tab].filter(k=>k.toLowerCase().includes(filter.text.toLowerCase()))
      delegate: Local.Press {
        required property string modelData
        width: GridView.view.cellWidth-4; height: GridView.view.cellHeight-4
        hint: modelData; selected: picker.chosen===modelData
        onClicked: { picker.chosen=modelData; nameField.text=modelData }
        Plugin.AppIcon {
          width: Style.space(28); height: width; y: Style.space(6); anchors.horizontalCenter: parent.horizontalCenter
          iconUrl: picker.panel.host.iconFor({id:"",icon:parent.modelData})
        }
        Local.Caption { text: parent.modelData; anchors.bottom: parent.bottom; bottomPadding: 4; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Style.font.caption }
      }
    }
    Row {
      width: parent.width; spacing: 6
      Local.Input { id: nameField; width: parent.width-50; text: picker.value; placeholder: picker.panel.t("Имя иконки","Icon name"); editor.onTextEdited: picker.chosen=text }
      Local.Press {
        text: picker.panel.prefs.data.favoriteIcons.includes(picker.chosen)?"󰓎":"󰓒"
        enabled: !!picker.chosen && picker.valid; hint: picker.panel.t("Избранные иконки","Favorite icons")
        onClicked: picker.panel.prefs.favorite("favoriteIcons",picker.chosen,0)
      }
    }
  }
}
