import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "." as Local

Column {
  id: page
  required property var panel
  property string status: ""
  readonly property string report: "Workspaces NT "+panel.updates.current+" · Omarchy "+version.text.trim().slice(0,32)+
    "\n"+(git.text()?"Git":"Local")+" · JSON: "+(panel.host.parsed?"OK":"Invalid")+" · "+panel.host.barSize+" px · "+Math.round(panel.host.dpr*100)+"%"+
    "\n"+theme.text().trim().slice(0,64)+" · "+icons.text().trim().slice(0,64)+" · "+panel.opts.style+" · "+panel.opts.display
  Process { command: ["omarchy","version"]; running: true; stdout: StdioCollector { id: version } }
  FileView { id: git; path: Qt.resolvedUrl("../.git/HEAD"); printErrors: false; blockAllReads: true }
  FileView { id: theme; path: Commons.Color.stateHome+"/omarchy/current/theme.name"; printErrors: false }
  FileView { id: icons; path: Commons.Color.stateHome+"/omarchy/current/icons.name"; printErrors: false }
  spacing: Style.space(8)
  Local.Caption { text: page.report; width: parent.width; wrapMode: Text.Wrap }
  Flow {
    width: parent.width; spacing: Style.space(5)
    Local.Press {
      text: page.panel.t("Проверить JSON","Validate JSON")
      onClicked: { page.panel.host.reread(); page.status=page.panel.host.parsed?"JSON ✓":"JSON ⚠" }
    }
    Local.Press {
      text: page.panel.t("Скопировать диагностику","Copy diagnostics")
      onClicked: { Quickshell.execDetached(["wl-copy","--",page.report]); page.status="✓" }
    }
    Local.Press { text: "Issue ↗"; onClicked: Qt.openUrlExternally(page.panel.updates.repo+"/issues/new") }
    Local.Caption { text: page.status }
  }
}
