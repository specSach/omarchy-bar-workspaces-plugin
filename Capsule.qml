import QtQuick
import qs.Commons
import qs.Ui
import "." as Local
import "WorkspaceModel.js" as Apps

Item {
  id: capsule
  required property var controller
  required property int workspaceId
  readonly property int modelData: workspaceId
  required property int index
  readonly property var host: controller
  readonly property bool vertical: host.vertical
  // Only watch this workspace's clients. Changes elsewhere may affect the
  // width budget, but shouldn't resolve these icons again.
  readonly property var workspace: host.workspaceById(modelData)
  readonly property var apps: workspace ? Apps.group(workspace.toplevels.values, key => host.entryFor(key)) : []
  readonly property int appCount: apps.length
  readonly property int capacity: host.capacities[host.ids.indexOf(modelData)] || 0
  readonly property int limit: host.maxIcons
  readonly property bool shown: host.activeWorkspaceId() === modelData
  readonly property bool hovered: host.hovered === capsule
  readonly property bool dropping: hovered && !!host.dragWindow && host.dragWindow.workspace?.id !== modelData
  readonly property bool occupied: appCount > 0
  readonly property bool urgent: !shown && apps.some(a => a.windows.some(w => w && w.urgent))
  readonly property string digit: String(host.slotOf(modelData) % host.slots)
  readonly property var colors: host.colors
  property real selection: shown ? 1 : 0
  property real fillLevel: occupied || hovered || shown ? 1 : 0
  Behavior on selection { NumberAnimation { duration: Style.duration(145); easing.type: Easing.OutCubic } }
  Behavior on fillLevel { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
  readonly property color background: Util.mix(colors.surface, colors.accent, selection)
  readonly property color labelColor: {
    if (fillLevel === 0) return Util.alpha(host.emptyInk, 0.6)
    const text = selection === 1 ? colors.selectedText : selection === 0 ? colors.idleText
      : colors.guard(background, Util.mix(colors.surfaceInk, colors.accentInk, selection))
    return fillLevel === 1 ? text : Util.mix(Util.alpha(host.emptyInk, 0.6), text, fillLevel)
  }
  readonly property int before: index > 0 && host.blockOf(modelData) !== host.block
    && host.blockOf(host.ids[index - 1]) === host.block ? host.guestGap : 0
  readonly property real length: before + (vertical ? strip.implicitHeight : strip.implicitWidth)
  width: vertical ? host.barSize : length
  height: vertical ? length : host.barSize

  ListModel { id: tiles }
  property bool ready: false
  function sync() {
    // A delegate may be detached between a client event and this callLater.
    if (capsule && capsule.parent && tiles) Apps.syncTiles(tiles, apps, capacity, limit)
  }
  function collect() {
    if (!tiles || !icons) return
    for (let i = tiles.count - 1; i >= 0; i--) {
      const tile = icons.itemAt(i)
      if (tile && tile.leaving && tile.progress === 0) tiles.remove(i)
    }
  }
  Component.onCompleted: {
    sync()
    ready = true
  }
  onAppsChanged: if (ready) Qt.callLater(sync)
  onCapacityChanged: if (ready) Qt.callLater(sync)
  onLimitChanged: if (ready) Qt.callLater(sync)
  onOccupiedChanged: if (!occupied && host.menuTarget === capsule) host.close()

  function overNumber(item, x, y) {
    return number.contains(number.mapFromItem(item, x, y))
  }
  function appAt(item, x, y) {
    for (let i = 0; i < icons.count; i++) {
      const tile = icons.itemAt(i)
      if (!tile || !tile.app || tile.progress <= 0.5 || !tile.hitArea.contains(tile.hitArea.mapFromItem(item, x, y))) continue
      return tile.app
    }
    return null
  }
  // Follow the incoming tile while its neighbours expand or collapse.
  function iconCenter(key) {
    const origin = (vertical ? y : x) + before
    for (let i = 0; i < icons.count; i++) {
      const tile = icons.itemAt(i)
      if (!tile || tile.leaving || tile.uid !== "app:" + key) continue
      return origin + (vertical ? tile.y + tile.height / 2 : tile.x + tile.width / 2) - strip.offset
    }
    return origin + (length - before) / 2
  }

  Rectangle {
    x: capsule.vertical ? host.inset : capsule.before
    y: capsule.vertical ? capsule.before : host.inset
    width: parent.width - (capsule.vertical ? host.inset * 2 : capsule.before)
    height: parent.height - (capsule.vertical ? capsule.before : host.inset * 2)
    radius: Math.min(width, height) / 2
    antialiasing: true
    color: Util.alpha(capsule.background, capsule.fillLevel * (0.96 + 0.04 * capsule.selection))
    Rectangle {
      anchors.fill: parent
      radius: parent.radius
      color: "transparent"
      border.width: Style.space(2)
      border.color: capsule.shown ? capsule.labelColor : capsule.colors.accent
      opacity: capsule.dropping ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
    }
    Rectangle {
      anchors.fill: parent
      radius: parent.radius
      color: capsule.labelColor
      opacity: capsule.hovered ? 0.07 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    }
  }

  Grid {
    id: strip
    x: capsule.vertical ? 0 : capsule.before
    y: capsule.vertical ? capsule.before : 0
    columns: capsule.vertical ? 1 : tiles.count + 1
    readonly property real fill: Math.min(1, Math.max(0,
      ((capsule.vertical ? implicitHeight : implicitWidth) - host.numberSize) / host.pitch))

    readonly property real offset: Style.space(4) * fill
    Item {
      width: capsule.vertical ? host.barSize : host.numberSize
      height: capsule.vertical ? host.numberSize : host.barSize
      WidgetButton {
        id: number
        bar: host.bar
        anchors.fill: parent
        anchors.rightMargin: capsule.vertical ? 0 : strip.offset
        anchors.bottomMargin: capsule.vertical ? strip.offset : 0
        text: capsule.digit
        labelVisible: false
        onPressed: mouseButton => {
          if (mouseButton !== Qt.LeftButton) return
          host.close()
          if (capsule.shown) host.cycleLayout()
          else host.focusWorkspace(capsule.modelData)
        }
      }
      Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: capsule.vertical ? 0 : -Style.space(2) * strip.fill
        anchors.verticalCenterOffset: capsule.vertical ? -Style.space(2) * strip.fill : 0
        textFormat: Text.PlainText
        text: number.text
        font.family: number.fontFamily
        font.pixelSize: Style.font.body
        font.bold: capsule.shown
        renderType: Text.NativeRendering
        scale: number.pressScale
        color: capsule.labelColor
      }
      Rectangle {
        visible: capsule.urgent
        x: Style.space(3)
        y: host.inset + Style.space(2)
        width: Style.space(4)
        height: width
        radius: width / 2
        color: capsule.colors.urgent
      }
    }

    Repeater {
      id: icons
      model: tiles
      Item {
        id: tile
        required property int index
        required property string uid
        required property string appId
        required property string iconName
        required property string label
        required property bool badge
        required property bool leaving
        readonly property Item hitArea: hit
        readonly property var app: badge || leaving ? null : capsule.apps.find(a => "app:" + a.key === uid)
        property bool entered: false
        Component.onCompleted: {
          if (capsule.ready) Qt.callLater(reveal)
          else entered = true
        }
        function reveal() { entered = true }
        property real progress: entered && !leaving ? 1 : 0
        Behavior on progress {
          enabled: capsule.ready
          NumberAnimation {
            duration: Style.duration(tile.leaving ? 150 : 200)
            easing.type: Easing.OutCubic
          }
        }
        onProgressChanged: if (leaving && progress === 0) Qt.callLater(capsule.collect)
        onLeavingChanged: if (leaving && progress === 0) Qt.callLater(capsule.collect)
        width: capsule.vertical ? host.barSize : host.pitch * progress
        height: capsule.vertical ? host.pitch * progress : host.barSize

        WidgetButton {
          id: hit
          anchors.fill: parent
          anchors.leftMargin: capsule.vertical ? 0 : -strip.offset
          anchors.topMargin: capsule.vertical ? -strip.offset : 0
          anchors.rightMargin: capsule.vertical || tile.index === tiles.count - 1 ? 0 : strip.offset
          anchors.bottomMargin: !capsule.vertical || tile.index === tiles.count - 1 ? 0 : strip.offset
          bar: host.bar
          hasVisualContent: !tile.leaving && tile.progress > 0.5
          labelVisible: false
          onPressed: mouseButton => {
            if (mouseButton !== Qt.LeftButton) return
            if (tile.badge) host.showMenu(capsule)
            else if (tile.app) host.activate(Apps.nextWindow(tile.app.windows, host.currentWindow(), 1))
          }
        }

        Item {
          // Snap the image's edges in bar coordinates. Rounding just the
          // local offset would blur every other tile at fractional scales.
          x: host.snap((tile.width - width) / 2 - (capsule.vertical ? 0 : strip.offset),
                       host.x + capsule.x + strip.x + tile.x)
          y: host.snap((tile.height - height) / 2 - (capsule.vertical ? strip.offset : 0),
                       host.y + capsule.y + strip.y + tile.y)
          width: host.iconSize
          height: width
          opacity: tile.entered && !tile.leaving ? 1 : 0
          Behavior on opacity {
            enabled: capsule.ready
            NumberAnimation { duration: Style.duration(tile.leaving ? 100 : 160); easing.type: Easing.OutCubic }
          }
          property real hoverScale: hit.tooltipHovered ? 1.04 : 1
          Behavior on hoverScale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
          scale: hit.pressScale * (0.95 + 0.05 * tile.progress) * hoverScale
          // Omarchy draws many transparent marks in the capsule's own
          // accent. Restore their native paper behind the mark on focus.
          Rectangle {
            anchors.centerIn: parent
            anchors.alignWhenCentered: false
            // Stay inside the SVG's optical bounds, including its padding.
            width: parent.width * 0.87
            height: width
            radius: width / 2
            color: capsule.colors.paper
            opacity: capsule.shown && image.themed ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Style.duration(145); easing.type: Easing.OutCubic } }
          }
          Local.AppIcon {
            id: image
            anchors.fill: parent
            iconUrl: tile.badge ? "" : host.iconFor({icon: tile.iconName, id: tile.appId})
          }
          Text {
            visible: image.missing
            anchors.fill: parent
            textFormat: Text.PlainText
            text: tile.badge ? tile.label : tile.label.charAt(0).toUpperCase()
            color: capsule.labelColor
            font.family: number.fontFamily
            font.pixelSize: tile.badge ? Style.font.caption : Style.font.bodySmall
            fontSizeMode: Text.HorizontalFit
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
          }
        }
      }
    }
  }
}
