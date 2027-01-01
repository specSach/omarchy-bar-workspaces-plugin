import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../Options.js" as O
import "Catalog.js" as C

Item {
  id: row
  required property var panel
  required property var spec
  readonly property string option: spec[0]
  readonly property var limits: O.ranges[option]
  readonly property var choices: O.enums[option]
  readonly property var value: panel.opts[option]
  readonly property bool toggle: typeof value === "boolean"
  readonly property bool narrow: width < Style.space(480) && !toggle
  readonly property bool favorite: panel.prefs.data.favorites.includes(option)
  readonly property bool changed: value!==panel.reference[option]
  readonly property var groupName: C.groups[option]
  readonly property int header: groupName && !panel.simple && panel.page!==8 && panel.page!==11 && !panel.modifiedOnly?Style.space(34):0
  readonly property var dependency: {
    const o=panel.opts
    if (option==="appCount" && !o.group) return ["group",true,panel.t("Включить группировку","Enable grouping")]
    if (option==="enterDelay" && !o.hoverMenu) return ["hoverMenu",true,panel.t("Включить открытие при наведении","Enable hover cards")]
    if (["threshold","dragPreview"].includes(option) && !o.dragWindows) return ["dragWindows",true,panel.t("Включить перенос","Enable dragging")]
    if (option==="iconSize" && o.iconSize>panel.preview.extent) return ["height",Math.min(32,o.iconSize+2),
      panel.t("Фактически: ","Rendered: ")+panel.preview.extent+" px · "+panel.t("Высота капсулы или панели","Limited by capsule or bar")]
    if (option==="motion" && !Style.duration(100)) return ["",0,panel.t("Анимации отключены в Omarchy","Animations disabled in Omarchy")]
    if (option==="gap" && o.style==="connected") return ["style","classic",panel.t("Единый стиль убирает зазор · Классика","Connected removes the gap · Use Classic")]
    if (option.endsWith("Ms") && o.motion!=="custom") return ["motion","custom",panel.t("Включить свои переходы","Enable custom transitions")]
    if (O.paints.includes(option) && (o.colors==="system" || (o.colors==="accent" && option!=="accent")))
      return ["colors","custom",panel.t("Включить свои цвета","Enable custom colors")]
    return null
  }
  readonly property bool blocked: !!dependency && !["iconSize","motion"].includes(option)
  readonly property string unit: spec[3] === undefined ? " px" : spec[3] === "ms" ? panel.t(" мс"," ms") : spec[3]
  readonly property string title: panel.simple && option==="cardStyle"?panel.t("Карточки окон","Window cards"):panel.t(spec[1],spec[2])
  objectName: option
  width: parent.width
  readonly property int line: Style.space(narrow ? 68 : 43)
  height: header+line+(dependency?Style.space(30):0)
  function formatted(v) {
    if (toggle) return v?panel.t("Вкл.","On"):panel.t("Выкл.","Off")
    if (limits) return v+unit
    if (choices) return panel.t(spec[3],spec[4]).split("|")[choices.indexOf(v)]
    return v||panel.t("Авто","Auto")
  }
  function explain() {
    const entry=C.help[option]
    const info=entry?panel.t(entry[0],entry[1]):option.endsWith("Ms")?panel.t("Длительность перехода. 0 мс — мгновенно. Проверьте через Ctrl + P.","Transition duration. 0 ms is instant. Press Ctrl + P to replay."):choices?panel.t(spec[3],spec[4]).split("|").join(" · "):
      limits?panel.t("Диапазон: ","Range: ")+limits[1]+"–"+limits[2]+unit:
      O.paints.includes(option)?panel.t("Выберите оттенок или верните цвет темы.","Choose a tint or restore the theme color."):
      panel.t("Сейчас: ","Current: ")+formatted(value)
    const extra=(limits?limits[1]+"–"+limits[2]+unit+" · ":"")+panel.t("По умолчанию: ","Default: ")+formatted(O.defaults()[option])+"\n"+
      (changed?panel.t("Для сравнения: ","Reference: ")+formatted(panel.reference[option])+"\n":"")+
      panel.t("ПКМ — сброс · ","Right-click resets · ")+option
    panel.tips.show(row,title,info,extra,option)
  }
  HoverHandler { id: hover; onHoveredChanged: if (hovered) row.explain(); else row.panel.tips.hide(row) }
  function focused(item) {
    if (item.activeFocus) {
      panel.reveal(row)
      explain()
    } else panel.tips.hide(row)
  }
  onValueChanged: if (panel?.tips && !panel.prefs.start) panel.tips.hide(row)
  Caption {
    visible: row.header>0; height: row.header; width: parent.width
    text: row.groupName?row.panel.t(row.groupName[0],row.groupName[1]).toUpperCase():""
    color: row.panel.accent; font.bold: true; font.pixelSize: Style.font.bodySmall
  }
  Rectangle {
    y: row.header; width: parent.width; height: row.line
    radius: Style.space(7)
    color: Util.alpha(row.panel.ink,hover.hovered?0.045:0)
  }
  function set(v) { panel.prefs.change(option,v) }
  function reset() { set(undefined) }
  MouseArea {
    y: row.header; width: parent.width; height: row.line
    acceptedButtons: Qt.RightButton | Qt.LeftButton
    onClicked: m => { if (m.button===Qt.RightButton) row.reset(); else if (row.toggle && !row.blocked) row.set(!row.value); else row.explain() }
  }
  Press {
    id: star
    visible: !row.panel.simple
    y: row.header+((row.narrow?Style.space(28):row.line)-height)/2
    width: Style.space(32); height: Style.space(28); subtle: true
    text: row.favorite ? "󰓎" : "󰓒"
    hint: row.favorite?row.panel.t("Убрать из избранного","Remove favorite"):row.panel.t("В избранное","Add favorite")
    ink: row.favorite?row.panel.accent:Util.alpha(row.panel.ink,0.52)
    onClicked: row.panel.favorite(row.option,0)
    onReset: if (row.favorite) row.panel.pick(row.title,row.panel.t(["Выше","Ниже"],["Move up","Move down"]),-1,i=>row.panel.favorite(row.option,i?1:-1))
  }
  Caption {
    x: row.panel.simple?Style.space(6):star.width; y: row.header
    width: (row.narrow?parent.width:controls.x)-x-Style.space(34)
    height: row.narrow ? Style.space(28) : row.line
    text: row.title
    wrapMode: Text.Wrap
    maximumLineCount: 2
  }
  Press {
    visible: (!row.panel.simple && row.changed) || hover.hovered || activeFocus
    x: (row.narrow?row.width:controls.x)-width
    y: star.y; width: star.width; height: star.height
    text: row.changed?"󰑐":"󰋖"; ink: row.panel.accent; subtle: true
    hint: row.changed?row.panel.t("Сбросить параметр","Reset setting"):row.title
    onClicked: if (row.changed) row.reset(); else row.explain()
    onReset: row.reset()
  }
  Press {
    visible: !!row.dependency; y: row.header+row.line
    width: parent.width; height: Style.space(28); alignLeft: true; subtle: true
    text: row.dependency?"󰋽   "+row.dependency[2]:""
    ink: row.panel.accent
    onClicked: if (row.dependency[0]) row.panel.prefs.change(row.dependency[0],row.dependency[1])
  }
  Loader {
    id: controls
    anchors.right: parent.right
    y: row.header+row.line-height
    enabled: !row.blocked; opacity: enabled?1:0.45
    height: Style.space(row.narrow ? 40 : 43)
    width: row.narrow ? row.width : row.toggle ? Style.space(44) : Math.min(row.width*0.49,Style.space(264))
    sourceComponent: row.toggle ? binary : row.limits ? numeric : row.choices ? select : colorField
  }
  Component {
    id: binary
    Item {
      activeFocusOnTab: true
      onActiveFocusChanged: row.focused(this)
      Accessible.role: Accessible.CheckBox
      Accessible.name: row.title
      Accessible.checked: row.value
      Accessible.onToggleAction: row.set(!row.value)
      Keys.onSpacePressed: row.set(!row.value)
      Keys.onReturnPressed: row.set(!row.value)
      Rectangle {
        anchors.centerIn: parent
        width: Style.space(37); height: Style.space(21); radius: height/2
        color: row.value ? row.panel.accent : Util.alpha(row.panel.ink,0.2)
        border.color: parent.activeFocus ? row.panel.ink : "transparent"
        Behavior on color { ColorAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
        Rectangle {
          width: parent.height-Style.space(6); height: width; radius: width/2
          anchors.verticalCenter: parent.verticalCenter
          x: row.value ? parent.width-width-Style.space(3) : Style.space(3)
          color: row.value ? row.panel.paper : row.panel.ink
          Behavior on x { NumberAnimation { duration: Style.duration(135); easing.type: Easing.OutCubic } }
        }
      }
    }
  }
  Component {
    id: numeric
    Item {
      Ui.PanelSlider {
        id: slider
        anchors.left: parent.left; anchors.right: number.left; anchors.rightMargin: Style.space(14)
        height: parent.height
        minimum: row.limits[1]; maximum: row.limits[2]
        step: 1; integer: true; activeFocusOnTab: true
        value: row.value
        fillColor: row.panel.accent
        knobColor: activeFocus ? row.panel.ink : row.panel.accent
        trackColor: Util.alpha(row.panel.ink,0.18)
        Accessible.name: row.title
        Accessible.role: Accessible.Slider
        onActiveFocusChanged: row.focused(this)
        onDraggingChanged: if (dragging) { row.panel.tips.hide(); row.panel.highlight=row.option; row.panel.prefs.begin() }
          else { row.panel.highlight=""; row.panel.prefs.finish() }
        onMoved: n => row.set(Math.round(n))
        onRightClicked: row.reset()
        Keys.onLeftPressed: row.set(Math.max(minimum,value-1))
        Keys.onRightPressed: row.set(Math.min(maximum,value+1))
      }
      Press {
        id: number
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: Style.space(76)
        text: row.value+row.unit
        onClicked: row.panel.prompt(row.title+" · "+slider.minimum+"–"+slider.maximum,String(row.value),s=>{
          const n = Number(s)
          if (!s.trim() || !O.valid(row.option,n)) return false
          row.set(n); return true
        })
        onReset: row.reset()
      }
    }
  }
  Component {
    id: select
    Item {
      Press {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        readonly property var labels: row.panel.t(row.spec[3],row.spec[4]).split("|")
        text: labels[row.choices.indexOf(row.value)]+"   󰅀"
        onClicked: {
          const basic=row.panel.simple && row.option==="motion"
          const list=basic?labels.slice(0,4):labels
          if (basic) list.push(row.panel.t("Настроить подробно…","More motion settings…"))
          row.panel.pick(row.title,list,row.choices.indexOf(row.value),i=>{
            if (basic && i===4) row.panel.modeSection(5)
            else row.set(row.choices[i])
          },row.option)
        }
        onReset: row.reset()
      }
    }
  }
  Component {
    id: colorField
    Item {
      Press {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        text: row.value || row.panel.t("Авто","Auto")
        onReset: row.reset()
        onClicked: row.panel.colorPrompt(row.title,row.value,s=>{
          if (!O.valid(row.option,s)) return false
          row.set(s); return true
        })
        Rectangle {
          anchors.left: parent.left; anchors.leftMargin: Style.space(12); anchors.verticalCenter: parent.verticalCenter
          width: Style.space(14); height: width; radius: width/2
          color: row.value || row.panel.accent
        }
      }
    }
  }
}
