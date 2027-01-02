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
  readonly property var opts: host.opts
  readonly property bool vertical: host.vertical
  // Only watch this workspace's clients. Changes elsewhere may affect the
  // width budget, but shouldn't resolve these icons again.
  readonly property var workspace: host.workspaceById(modelData)
  readonly property var apps: workspace ? Apps.group(workspace.toplevels.values, key => host.entryFor(key)) : []
  readonly property var tileApps: opts.icons === "none" || opts.style === "numbers" || opts.privacy==="full" || (opts.icons === "active" && !shown)
    ? [] : Apps.tiles(apps,opts,host.config,opts.activeFirst && shown ? host.currentWindow() : null,opts.sort==="opened"?host.opening:[]).concat(host.pinsFor(modelData,apps))
  readonly property int appCount: apps.length
  readonly property int capacity: host.capacities[slotIndex] || 0
  readonly property int limit: host.maxIcons
  readonly property bool shown: host.activeWorkspaceId() === modelData
  readonly property bool hovered: host.hovered === capsule
  readonly property bool dropping: hovered && !!host.dragWindow && host.dragWindow.workspace?.id !== modelData
  readonly property bool occupied: appCount > 0
  readonly property bool marker: !occupied && !tileApps.length && !shown && !hovered &&
    (opts.empty==="dot" || opts.empty==="dash")
  property real markLevel: marker?1:0
  Behavior on markLevel { NumberAnimation { duration: host.duration(105,"hoverMs"); easing.type: Easing.OutCubic } }
  readonly property bool urgent: !shown && apps.some(a => a.windows.some(w => w && w.urgent))
  readonly property string digit: String(opts.ten ? host.slotOf(modelData) : host.slotOf(modelData) % host.slots)
  readonly property bool drawNumber: !capacity || !tileApps.length ||
    (opts.style !== "icons" && (opts.numbers === "always" || (opts.numbers === "active" && shown)))
  readonly property int numberExtent: opts.fixedWidth && !tileApps.length ? host.numberSize+capacity*host.pitch :
    drawNumber || opts.fixedWidth ? host.numberSize : Style.space(opts.padding * 2)
  readonly property var colors: host.colors
  readonly property bool gliding: host.ribbon.moving
  readonly property real overlap: gliding ? Math.max(0,Math.min(1,
    (host.ribbon.position+host.ribbon.extent-(vertical?y:x)-before)/Math.max(1,length-before),
    ((vertical?y:x)+length-host.ribbon.position)/Math.max(1,length-before))) : 0
  property real selection: shown ? 1 : 0
  property real fillLevel: occupied || hovered || shown ? 1 : 0
  Behavior on selection { enabled: opts.motion!=="flow"; NumberAnimation { duration: host.duration(145,"switchMs"); easing.type: Easing.OutCubic } }
  Behavior on fillLevel { NumberAnimation { duration: host.duration(120,"hoverMs"); easing.type: Easing.OutCubic } }
  readonly property color background: Util.mix(colors.surface, colors.accent, selection)
  readonly property color labelColor: {
    if (gliding && opts.style!=="outline" && opts.opacity>=35)
      return overlap>0.48?colors.selectedText:colors.idleText
    if (fillLevel === 0) return Util.alpha(host.emptyInk, opts.empty === "show" ? 1 : 0.6)
    if (opts.style === "outline" || opts.opacity < 35 || (opts.style === "minimal" && !shown)) return host.emptyInk
    const text = selection === 1 ? colors.selectedText : selection === 0 ? colors.idleText
      : colors.guard(background, Util.mix(colors.surfaceInk, colors.accentInk, selection))
    return fillLevel === 1 ? text : Util.mix(Util.alpha(host.emptyInk, 0.6), text, fillLevel)
  }
  readonly property int slotIndex: host.ids.indexOf(modelData)
  readonly property int before: slotIndex > 0 && host.blockOf(modelData) !== host.block
    && host.blockOf(host.ids[slotIndex - 1]) === host.block ? host.guestGap : 0
  readonly property real length: closing ? closingSize :
    before + (opts.fixedWidth ? host.numberSize + capacity * host.pitch : vertical ? strip.implicitHeight : strip.implicitWidth)
  width: vertical ? host.barSize : length
  height: vertical ? length : host.barSize
  // Keep the last measured span during a dynamic removal. The model no
  // longer owns this workspace, so it must not be a pointer target.
  property bool closing: false
  property real closingSize: 0
  property real closingStart: 0
  enabled: !closing
  clip: closing
  opacity: closing ? Math.max(0,closingSize / Math.max(1,closingStart)) : 1
  function retire() {
    closingStart = closingSize = length
    closing = true
    collapse.start()
  }
  function revive() {
    collapse.stop()
    closing = false
  }
  NumberAnimation {
    id: collapse
    target: capsule; property: "closingSize"; to: 0
    duration: host.duration(175,"hideMs")
    easing.type: Easing.OutCubic
    onFinished: Qt.callLater(host.syncDesks)
  }

  ListModel { id: tiles }
  property var previousApps: []
  property bool ready: false
  function sync() {
    // A delegate may be detached between a client event and this callLater.
    if (capsule && capsule.parent && tiles && tileApps) {
      const real=tileApps.filter(a=>!a.launch)
      const visible=real.length>=Math.min(capacity,limit) ? real : tileApps.slice(0,Math.min(limit,capacity))
      previousApps=opts.motion==="flow" && opts.dragPreview?real:[]
      Apps.syncTiles(tiles,visible,capacity,limit,opts.overflow,opts.sort!=="stable")
      if (host.flight?.destination) Qt.callLater(host.flight.settle)
    }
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
  onTileAppsChanged: if (ready) Qt.callLater(sync)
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
      return tile.app.launch?null:tile.app
    }
    return null
  }
  // The press originates in rendered coordinates, including partial slots.
  function iconCenter(key,strict=false) {
    const origin = (vertical ? y : x) + before
    for (let i = 0; i < icons.count; i++) {
      const tile = icons.itemAt(i)
      if (!tile || tile.leaving || tile.uid !== "app:" + key) continue
      return origin + (vertical ? tile.y + tile.height / 2 : tile.x + tile.width / 2) - strip.offset
    }
    return strict?-1:origin + (length - before) / 2
  }

  // Predict the settled geometry from the actual visual order, ignoring
  // collapsing slots and the Grid's not-yet-positioned (x=0) new delegates.
  function settledSpan(key) {
    let count = 0, index = -1, badge = -1
    for (let i = 0; i < tiles.count; i++) {
      const tile = tiles.get(i)
      if (tile.leaving) continue
      if (tile.uid === "app:" + key) index = count
      if (tile.badge) badge = count
      count++
    }
    const size = opts.fixedWidth ? host.numberSize + capacity * host.pitch : numberExtent + count * host.pitch
    if (index < 0) index = badge
    return {size: before + size, center: before + (index < 0 ? size / 2 :
      numberExtent + (index + 0.5) * host.pitch - Style.space(opts.padding))}
  }

  Rectangle {
    x: capsule.vertical ? host.inset : capsule.before
    y: capsule.vertical ? capsule.before : host.inset
    width: parent.width - (capsule.vertical ? host.inset * 2 : capsule.before)
    height: parent.height - (capsule.vertical ? capsule.before : host.inset * 2)
    radius: Math.min(width, height) * opts.radius / 200
    antialiasing: true
    readonly property real strength: opts.style === "outline" ? 0.15 : opts.style === "soft" ? 0.72 :
      opts.style === "minimal" || opts.style === "connected" ? capsule.selection : 0.96 + 0.04 * capsule.selection
    color: capsule.gliding ? Util.alpha(capsule.colors.surface,
      (opts.style==="connected" || opts.style==="minimal"?0:0.96)*(1-capsule.overlap)*capsule.fillLevel*opts.opacity/100) :
      Util.alpha(capsule.background, capsule.fillLevel * strength * opts.opacity / 100)
    border.width: capsule.gliding && capsule.overlap>0.2?0:opts.style === "outline" ? Math.max(1,opts.border) : opts.border
    border.color: Util.alpha(capsule.colors.accent, capsule.fillLevel * (0.36 + 0.64 * capsule.selection))
    Rectangle {
      anchors.fill: parent
      radius: parent.radius
      color: "transparent"
      border.width: Style.space(2)
      border.color: capsule.colors.drop || (capsule.shown ? capsule.labelColor : capsule.colors.accent)
      opacity: capsule.dropping ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: host.duration(110,"hoverMs"); easing.type: Easing.OutCubic } }
    }
    Rectangle {
      anchors.fill: parent
      radius: parent.radius
      color: capsule.colors.hover || capsule.labelColor
      opacity: capsule.hovered ? 0.07 : 0
      Behavior on opacity { NumberAnimation { duration: host.duration(120,"hoverMs"); easing.type: Easing.OutCubic } }
    }
  }

  Grid {
    id: strip
    x: capsule.vertical ? 0 : capsule.before
    y: capsule.vertical ? capsule.before : 0
    columns: capsule.vertical ? 1 : tiles.count + 1
    readonly property real fill: Math.min(1, Math.max(0,
      ((capsule.vertical ? implicitHeight : implicitWidth) - capsule.numberExtent) / host.pitch))

    readonly property real offset: Style.space(opts.padding) * fill
    Item {
      width: capsule.vertical ? host.barSize : capsule.numberExtent
      height: capsule.vertical ? capsule.numberExtent : host.barSize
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
          const action = capsule.shown ? opts.activeClick : opts.numberClick
          if (action === "layout") host.cycleLayout()
          else if (action === "focus") host.focusWorkspace(capsule.modelData)
          else if (action === "menu") host.showMenu(capsule)
        }
      }
      Text {
        anchors.centerIn: parent
        visible: capsule.drawNumber
        opacity: 1-capsule.markLevel
        anchors.horizontalCenterOffset: capsule.vertical ? 0 : -strip.offset / 2
        anchors.verticalCenterOffset: capsule.vertical ? -strip.offset / 2 : 0
        textFormat: Text.PlainText
        text: number.text
        font.family: number.fontFamily
        font.pixelSize: Math.min(host.barSize - 2, Style.space(opts.fontSize))
        font.bold: capsule.shown
        renderType: Text.NativeRendering
        scale: number.pressScale
        color: capsule.labelColor
      }
      Rectangle {
        anchors.centerIn: parent
        visible: capsule.markLevel>0
        opacity: capsule.markLevel*0.76
        color: capsule.labelColor
        width: Style.space(opts.empty==="dash"?9:4)
        height: Style.space(opts.empty==="dash"?2:4)
        radius: height/2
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
        readonly property var app: badge || leaving ? null : capsule.tileApps.find(a => "app:" + a.key === uid)
        readonly property bool receiving: host.flight.destination===capsule &&
          host.flight.key===tile.app?.key && tile.app?.windows.length===1
        readonly property var focusClient: capsule.shown && tile.app?.windows.includes(host.focusClient)?host.focusClient:null
        onFocusClientChanged: if (focusClient && capsule.ready && tile.entered && opts.motion==="flow") pulse.restart()
        property real emphasis: 1
        SequentialAnimation {
          id: pulse
          NumberAnimation { target: tile; property: "emphasis"; to: 1.105; duration: host.duration(72,"hoverMs"); easing.type: Easing.OutCubic }
          NumberAnimation { target: tile; property: "emphasis"; to: 1; duration: host.duration(130,"hoverMs"); easing.type: Easing.OutCubic }
        }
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
            duration: tile.leaving ? host.duration(150,"hideMs") : host.duration(200,"showMs")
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
            if (tile.app?.launch) host.launchHere(tile.app.launch,capsule.modelData)
            else if (tile.badge || opts.iconClick === "menu") host.showMenu(capsule)
            else if (tile.app && opts.iconClick !== "none") host.activate(Apps.nextWindow(tile.app.windows, host.currentWindow(), opts.iconClick === "cycle" ? 1 : 0))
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
          opacity: tile.entered && !tile.leaving ? tile.receiving ? host.flight.handoff : tile.app?.launch ? 0.53 : 1 : 0
          Behavior on opacity {
            enabled: capsule.ready && !tile.receiving
            NumberAnimation { duration: tile.leaving ? host.duration(100,"hideMs") : host.duration(160,"showMs"); easing.type: Easing.OutCubic }
          }
          property real hoverScale: hit.tooltipHovered ? opts.hoverScale / 100 : 1
          Behavior on hoverScale { NumberAnimation { duration: host.duration(100,"hoverMs"); easing.type: Easing.OutCubic } }
          scale: hit.pressScale * (0.95 + 0.05 * tile.progress) * Math.max(hoverScale,tile.emphasis)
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
            Behavior on opacity { NumberAnimation { duration: host.duration(145,"switchMs"); easing.type: Easing.OutCubic } }
          }
          Local.AppIcon {
            id: image
            fadeTime: host.duration(200,"themeMs")
            anchors.fill: parent
            iconUrl: tile.badge || Apps.masked(opts,host.config.rules,tile.appId) ? "" : host.iconFor({icon: tile.iconName, id: tile.appId})
          }
          Text {
            visible: image.missing
            anchors.fill: parent
            textFormat: Text.PlainText
            text: tile.badge ? tile.label : Apps.masked(opts,host.config.rules,tile.appId) ? "" : tile.label.charAt(0).toUpperCase()
            color: capsule.labelColor
            font.family: number.fontFamily
            font.pixelSize: tile.badge ? Style.font.caption : Style.font.bodySmall
            fontSizeMode: Text.HorizontalFit
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
          }
          Loader {
            active: opts.appCount && !!tile.app && tile.app.windows.length > 1
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: -Style.space(2)
            sourceComponent: Rectangle {
              height: Style.space(10); width: Math.max(height,amount.implicitWidth+2)
              radius: height/2; color: capsule.labelColor
              Text {
                id: amount
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: String(tile.app?.windows.length || 0)
                color: capsule.background
                font.pixelSize: Style.space(8); font.bold: true
              }
            }
          }
        }
      }
    }
  }
}
