import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local
import "WorkspaceModel.js" as Apps

PopupCard {
  id: menu
  required property var controller
  required property var target
  readonly property var colors: controller.colors
  readonly property var opts: controller.opts
  property string actionUid: ""
  property bool picking: false
  function t(a,b) { return opts.language==="ru" ? a : b }
  bar: controller.bar
  // Keep the native panel indicator off the workspace strip.
  owner: header
  anchorItem: target || controller
  triggerMode: "hover"
  open: controller.menuRequested && controller.available && !!target && target.occupied
  padding: Style.space(10)
  margin: Style.space(5)
  borderColor: colors.cardBorder
  contentWidth: fittedContentWidth(Style.space(opts.cardWidth))
  readonly property bool gridMode: opts.cardStyle==="grid"
  readonly property bool mapped: opts.showMap || opts.cardStyle==="map"
  readonly property var parts: controller.config.parts
  readonly property int fixed: header.height+mapBox.height+actions.height+hint.height
  readonly property int bodyHeight: Math.max(0,header.parent.height-fixed)
  function offset(key) {
    const sizes={heading:header.height,map:mapBox.height,windows:bodyHeight,actions:actions.height,hint:hint.height}
    return parts.slice(0,parts.indexOf(key)).reduce((h,k)=>h+sizes[k],0)
  }
  property string pointed: ""
  readonly property int columns: Math.max(2,Math.floor(contentWidth/Style.space(114)))
  readonly property int gridRow: Style.space(67)
  contentHeight: fittedContentHeight(fixed+(gridMode ? Math.min(opts.cardRows,Math.ceil(windowCount/columns))*gridRow : Math.min(rowsHeight,rowLimit)))
  readonly property int rowLimit: {
    let h=0
    for (let i=0;i<Math.min(opts.cardRows,rows.count);i++) h+=rows.get(i).first ? firstHeight : nextHeight
    return h
  }
  readonly property int firstHeight: Style.space(opts.cardStyle==="compact"?Math.max(30,opts.cardIcon+4):opts.cardStyle==="detailed"?55:44)
  readonly property int nextHeight: Style.space(26)
  property int groups: 0
  property int windowCount: 0
  readonly property int rowsHeight: groups * firstHeight + (windowCount - groups) * nextHeight
  property int workspaceId: -1
  property string digit: ""
  property string mode: ""
  property string selected: ""

  // PopupCard exposes borderColor but not its fill. Bind only the native
  // surface of this card, falling back to the shell fill on other versions.
  property Binding fillBinding: Binding {
    target: header.parent?.parent instanceof BorderSurface ? header.parent.parent : null
    property: "color"
    value: menu.colors.card
    when: !!target && menu.visible
  }

  // Only watch titles while open. Keep the final text, geometry and selection
  // through PopupCard's exit; no toplevel references survive in the model.
  property ListModel windowRows: ListModel { id: rows }
  // Only rebuild the model on structural changes. A busy terminal can
  // change its title many times a second, even while scrolled off screen.
  readonly property var snapshot: open ? target.apps : null
  readonly property var clients: {
    if (!snapshot) return null
    const index = new Map()
    for (const app of snapshot)
      for (const win of app.windows)
        if (win) index.set(Apps.addressOf(win), win)
    return index
  }
  readonly property string current: open && opts.highlight ? Apps.addressOf(controller.currentWindow()) : ""
  readonly property string currentMode: open ? controller.menuMode : ""
  onCurrentChanged: if (open) selected = current
  onCurrentModeChanged: if (open) mode = currentMode
  onSnapshotChanged: Qt.callLater(updateList)
  onTargetChanged: Qt.callLater(updateList)
  onOptsChanged: Qt.callLater(updateList)
  function updateList() {
    if (!open) {
      if (!visible) { rows.clear(); workspaceId = -1 }
      return
    }
    const changed = workspaceId !== target.modelData
    if (changed) { rows.clear(); actionUid="" }
    workspaceId = target.modelData
    digit = target.digit
    selected = current
    mode = currentMode
    if (changed && mapped) controller.refreshMap()
    const groupsData=opts.groupMenu && !gridMode ? snapshot : Apps.split(snapshot)
    Apps.reconcile(rows, Apps.menuRows(groupsData))
    groups = groupsData.length
    if (!clients.has(actionUid)) actionUid=""
    windowCount = rows.count
    if (changed) {
      list.positionViewAtBeginning()
      anchor.updateAnchor()
    }
  }
  function choose(uid) {
    if (!open || workspaceId !== target.modelData) return
    const win = clients.get(uid)
    if (win) controller.activate(win)
  }
  function act(uid,action) {
    if (!open || workspaceId!==target.modelData) return
    const win=clients.get(uid)
    if (!win) return
    if (action==="move") { actionUid=uid; picking=true; return }
    if (action==="copy" && Apps.titles(opts) && !Apps.masked(opts,controller.config.rules,win.wayland?.appId||win.lastIpcObject?.class||"") && win.title)
      Quickshell.execDetached(["wl-copy","--",String(win.title).slice(0,4096)])
    if (action==="close" && opts.closeButton && win.wayland) win.wayland.close()
    if (typeof action==="number") controller.moveWindow(win,action)
    actionUid=""
  }

  Item {
    id: header
    function close() { menu.controller.close() }
    Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
    width: parent.width
    y: menu.offset("heading")
    height: menu.opts.showNumber || menu.opts.showCount || menu.opts.showLayout || find.visible ? Style.space(26) : 0
    visible: height>0
    Text {
      id: desk
      anchors.left: parent.left
      anchors.leftMargin: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: menu.opts.showNumber?strings.t("workspace").arg(menu.digit):""
      color: menu.colors.cardText
      font.family: Style.font.family
      font.bold: true
      font.pixelSize: Style.font.body
    }
    Text {
      anchors.left: desk.right
      anchors.leftMargin: Style.space(10)
      anchors.right: count.left
      anchors.rightMargin: Style.space(5)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: menu.mode ? menu.controller.modeGlyph(menu.mode) + " " + (menu.mode === "dwindle" ? "tiling" : menu.mode) : ""
      elide: Text.ElideRight
      color: menu.colors.cardText
      opacity: 0.66
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
    Text {
      id: count
      anchors.right: find.left
      anchors.rightMargin: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: menu.opts.showCount ? strings.tn("windows", menu.windowCount).arg(Commons.I18n.formatNumber(menu.windowCount)) : ""
      color: menu.colors.cardText
      opacity: 0.8
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
    Text {
      id: find
      anchors.right: parent.right
      visible: menu.windowCount>menu.opts.cardRows
      width: visible ? Style.space(24) : 0; height: parent.height
      horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
      textFormat: Text.PlainText; text: "󰍉"
      font.family: Style.font.family; color: menu.colors.cardText
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: menu.controller.searchWindows(menu.workspaceId) }
    }
  }

  ListView {
    id: list
    y: menu.offset("windows")
    height: menu.bodyHeight
    visible: !menu.gridMode
    width: parent.width
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: menu.gridMode?null:rows
    add: Transition {
      NumberAnimation { property: "opacity"; from: 0; to: 1; duration: menu.controller.duration(160,"showMs"); easing.type: Easing.OutCubic }
    }
    remove: Transition {
      NumberAnimation { property: "opacity"; to: 0; duration: menu.controller.duration(100,"hideMs"); easing.type: Easing.OutCubic }
    }
    displaced: Transition {
      NumberAnimation { property: "y"; duration: menu.controller.duration(160,"moveMs"); easing.type: Easing.OutCubic }
    }
    delegate: Rectangle {
      id: row
      required property string uid
      required property string appId
      required property string appName
      required property string iconName
      readonly property var client: menu.clients?.get(uid)
      readonly property bool masked: Apps.masked(menu.opts,menu.controller.config.rules,appId)
      readonly property bool privateRow: masked || !Apps.titles(menu.opts)
      readonly property var liveTitle: privateRow ? "" : client ? String(client.title || "").slice(0, 512).replace(/[\r\n\t]/g, " ") : null
      property string caption: ""
      onLiveTitleChanged: if (liveTitle !== null) caption = liveTitle
      required property bool first
      required property int total
      readonly property bool current: uid === menu.selected
      property real highlight: area.containsMouse || menu.pointed===uid ? 0.17 : current ? 0.12 : 0
      Behavior on highlight { NumberAnimation { duration: menu.controller.duration(120,"hoverMs"); easing.type: Easing.OutCubic } }
      width: list.width
      height: first ? menu.firstHeight : menu.nextHeight
      radius: Style.space(6)
      color: Util.alpha(current ? menu.colors.accent : menu.colors.cardText, highlight)
      Loader {
        id: logo
        anchors.left: parent.left
        anchors.leftMargin: Style.space(7)
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(menu.opts.cardIcon)
        height: width
        active: row.first && !row.masked
        sourceComponent: Local.AppIcon {
          fadeTime: menu.controller.duration(200,"themeMs")
          iconUrl: menu.controller.iconFor({id: row.appId, icon: row.iconName})
          Text {
            anchors.centerIn: parent
            visible: parent.missing
            textFormat: Text.PlainText
            text: row.appName.charAt(0).toUpperCase()
            color: menu.colors.cardText
            font.pixelSize: Style.font.body
          }
        }
      }
      Text {
        id: badge
        anchors.right: parent.right
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: hover.hovered ? "•••" : menu.opts.showCount && row.first && row.total > 1 ? "×" + Commons.I18n.formatNumber(row.total) : ""
        color: menu.colors.cardText
        opacity: 0.8
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
      Column {
        anchors.left: logo.right
        anchors.leftMargin: Style.space(9)
        anchors.right: badge.left
        anchors.rightMargin: Style.space(4)
        anchors.verticalCenter: parent.verticalCenter
        Text {
          visible: row.first || row.privateRow
          width: parent.width
          textFormat: Text.PlainText
          text: row.masked ? menu.t("Окно","Window") : menu.opts.cardStyle==="compact" && row.caption?row.caption:row.appName
          color: menu.colors.cardText
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
          elide: Text.ElideRight
          maximumLineCount: 1
        }
        Text {
          width: parent.width
          visible: !row.privateRow && (!row.first || menu.opts.cardStyle!=="compact") && (row.total > 1 || (row.caption !== "" && row.caption !== row.appName))
          textFormat: Text.PlainText
          text: row.caption || row.appName
          color: menu.colors.cardText
          opacity: row.current ? 1 : 0.78
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: row.current
          elide: Text.ElideRight
          maximumLineCount: 1
        }
        Text {
          visible: row.first && menu.opts.cardStyle==="detailed" && !row.masked
          textFormat: Text.PlainText
          text: row.appId
          width: parent.width; elide: Text.ElideRight; maximumLineCount: 1
          color: menu.colors.cardText; opacity: 0.62
          font.family: Style.font.family; font.pixelSize: Style.font.caption
        }
      }
      HoverHandler {
        id: hover
        onHoveredChanged: if (hovered) menu.pointed=row.uid; else if (menu.pointed===row.uid) menu.pointed=""
      }
      MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m=>{
          if (m.button===Qt.RightButton || (hover.hovered && m.x>=width-Style.space(30))) {
            menu.picking=false
            menu.actionUid=row.uid
          } else menu.choose(row.uid)
        }
      }
      Loader {
        anchors.fill: parent
        active: menu.actionUid===row.uid
        sourceComponent: Rectangle {
          radius: Style.space(5)
          color: menu.colors.card
          MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: menu.actionUid="" }
          Row {
            anchors.fill: parent
            Repeater {
              model: menu.picking ? menu.controller.ids.concat(["cancel"]) :
                ["move"].concat(row.privateRow?[]:["copy"],menu.opts.closeButton && row.client?.wayland?["close"]:[],["cancel"])
              Text {
                required property var modelData
                width: parent.width/(parent.children.length-1)
                height: parent.height
                textFormat: Text.PlainText
                text: modelData==="cancel"?"󰅖":modelData==="move"?menu.t("Перенос","Move"):
                  modelData==="copy"?menu.t("Копия","Copy"):modelData==="close"?menu.t("Закрыть","Close"):
                  String(menu.controller.slotOf(modelData)%(menu.opts.ten?11:10))
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                font.family: Style.font.family; font.pixelSize: Style.font.bodySmall
                fontSizeMode: Text.HorizontalFit
                color: modelData==="close" ? menu.colors.urgent : hit.containsMouse?menu.colors.accent:menu.colors.cardText
                opacity: modelData===menu.workspaceId ? 0.4 : 1
                MouseArea {
                  id: hit
                  anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                  onClicked: menu.act(row.uid,parent.modelData)
                }
              }
            }
          }
        }
      }
    }
  }
  Loader {
    id: mapBox
    y: menu.offset("map"); width: parent.width; height: active && item?.hasData?Style.space(114):0
    active: menu.mapped && menu.open
    sourceComponent: Local.WindowMap { popup: menu }
  }
  Loader {
    y: menu.offset("windows"); width: parent.width; height: menu.bodyHeight
    active: menu.gridMode
    sourceComponent: GridView {
      id: cards
      clip: true; cellWidth: width/menu.columns; cellHeight: menu.gridRow
      model: rows
      delegate: Rectangle {
        id: cell
        required property string appId
        required property string appName
        required property string iconName
        required property string uid
        readonly property bool hiddenApp: Apps.masked(menu.opts,menu.controller.config.rules,appId)
        width: cards.cellWidth-3; height: cards.cellHeight-3
        radius: Style.space(6); color: Util.alpha(menu.colors.cardText,click.containsMouse||menu.pointed===uid?0.17:menu.selected===uid?0.12:0.045)
        Local.AppIcon {
          width: Style.space(menu.opts.cardIcon); height: width; y: Style.space(5); anchors.horizontalCenter: parent.horizontalCenter
          iconUrl: cell.hiddenApp?"":menu.controller.iconFor({icon:cell.iconName,id:cell.appId})
        }
        Text {
          textFormat: Text.PlainText; width: parent.width-8; x: 4; y: parent.height-height-Style.space(6)
          text: cell.hiddenApp?"•••":(Apps.titles(menu.opts)?menu.clients?.get(cell.uid)?.title:"") || cell.appName
          color: menu.colors.cardText; font.family: Style.font.family; font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight; maximumLineCount: 1; horizontalAlignment: Text.AlignHCenter
        }
        MouseArea {
          id: click; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onEntered: menu.pointed=cell.uid
          onExited: if (menu.pointed===cell.uid) menu.pointed=""
          onClicked: m=>m.button===Qt.LeftButton?menu.choose(cell.uid):menu.controller.tool("move",menu.workspaceId,menu.clients.get(cell.uid))
        }
      }
    }
  }
  Text {
    id: actions
    y: menu.offset("actions"); height: menu.opts.showTools?Style.space(30):0; visible: height>0; width: parent.width
    textFormat: Text.PlainText; color: menu.colors.cardText; font.family: Style.font.family; font.pixelSize: Style.font.body
    verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
    text: menu.t("Действия со столом  →","Workspace actions  →")
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: menu.controller.tool("actions",menu.workspaceId) }
  }
  Text {
    id: hint
    y: menu.offset("hint"); height: menu.opts.showHints?Style.space(24):0; visible: height>0; width: parent.width
    textFormat: Text.PlainText; color: menu.colors.cardText; opacity: 0.78; verticalAlignment: Text.AlignVCenter
    font.family: Style.font.family; font.pixelSize: Style.font.caption; fontSizeMode: Text.HorizontalFit
    text: menu.t("ЛКМ · перейти    ПКМ · ","Click · focus    Right-click · ")+(menu.gridMode?menu.t("перенос","move"):menu.t("действия","actions"))
  }
}
