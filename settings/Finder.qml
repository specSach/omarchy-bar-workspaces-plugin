import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../WorkspaceModel.js" as Apps
import "." as Local

Item {
  id: root
  required property var host
  required property int workspaceId
  readonly property var workspace: host.workspaceById(workspaceId)
  readonly property var matches: {
    const q=query.text.trim().toLowerCase()
    const out=[]
    for (const app of Apps.group(workspace?.toplevels.values || [],key=>host.entryFor(key))) {
      for (const win of app.windows) {
        const title=host.opts.privateTitles ? "" : String(win.title || "").slice(0,512)
        const label=app.name+(title?"   ·   "+title:"")
        if (label.toLowerCase().includes(q)) out.push({win,label})
      }
    }
    return out
  }
  function choose(i) {
    const win=matches[i]?.win
    if (win) { host.activate(win); host.endSearch() }
  }
  PanelWindow {
    screen: root.host.QsWindow.window.screen
    anchors { left: true; right: true; top: true; bottom: true }
    color: Util.alpha(Commons.Color.background,0.42)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    MouseArea { anchors.fill: parent; onClicked: root.host.endSearch() }
    Rectangle {
      anchors.centerIn: parent
      width: Math.min(parent.width-24,Style.space(540))
      height: Math.min(parent.height-24,Style.space(410))
      radius: Style.space(13)
      color: Commons.Color.popups.background; border.color: Commons.Color.popups.border
      Keys.onEscapePressed: root.host.endSearch()
      Keys.onUpPressed: list.decrementCurrentIndex()
      Keys.onDownPressed: list.incrementCurrentIndex()
      Local.Input {
        id: query
        x: Style.space(14); y: x; width: parent.width-2*x
        placeholder: root.host.opts.language==="ru"?"Поиск окна":"Find a window"
        Component.onCompleted: editor.forceActiveFocus()
        onAccepted: root.choose(list.currentIndex)
      }
      ListView {
        id: list
        anchors.top: query.bottom; anchors.bottom: parent.bottom; anchors.margins: query.x
        x: query.x; width: query.width; clip: true
        model: root.matches
        delegate: Local.Press {
          required property int index
          required property var modelData
          alignLeft: true; width: list.width; subtle: true
          selected: ListView.isCurrentItem; text: modelData.label
          onClicked: root.choose(index)
        }
      }
    }
  }
}
