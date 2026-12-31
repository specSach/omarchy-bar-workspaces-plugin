import QtQuick
import qs.Commons
import qs.Commons as Commons

// Animate resolved roles once per bar. Behaviors retarget from the current
// frame. Keep hover/focus progress independent of palette changes.
QtObject {
  id: colors
  component Tint: ColorAnimation {
    duration: Style.duration(250)
    easing.type: Easing.OutCubic
  }
  component TextTint: ColorAnimation {
    duration: Style.duration(220)
    easing.type: Easing.OutCubic
  }

  function contrast(a, b) {
    const x = Util.luminance(a) + 0.05, y = Util.luminance(b) + 0.05
    return Math.max(x, y) / Math.min(x, y)
  }
  function readable(bg, first, second) {
    if (contrast(bg, first) >= 4.5) return first
    if (contrast(bg, second) >= 4.5) return second
    return Util.luminance(bg) > 0.179 ? Qt.color("black") : Qt.color("white")
  }
  // When light and dark swap, two interpolated colors can meet in the
  // middle. Protect small text through those frames.
  function guard(bg, text) {
    return contrast(bg, text) >= 3 ? text
      : Util.luminance(bg) > 0.179 ? Qt.color("black") : Qt.color("white")
  }

  readonly property color base: Util.alpha(Commons.Color.bar.background, 1)
  readonly property color ink: Commons.Color.bar.text
  readonly property color selected: contrast(Commons.Color.accent, base) >= 2
    ? Commons.Color.accent : Util.mix(Commons.Color.accent, ink, 0.55)
  readonly property color idle: Util.mix(base, ink, 0.085)
  property color paper: base
  property color accent: selected
  property color surface: idle
  property color accentInk: readable(selected, base, ink)
  property color surfaceInk: readable(idle, ink, base)
  property color urgent: Commons.Color.urgent
  property color card: Commons.Color.popups.background
  property color cardBorder: Commons.Color.popups.border
  property color cardInk: Commons.Color.popups.text
  readonly property color cardText: guard(card, cardInk)
  readonly property color selectedText: guard(accent, accentInk)
  readonly property color idleText: guard(surface, surfaceInk)
  Behavior on paper { Tint {} }
  Behavior on accent { Tint {} }
  Behavior on surface { Tint {} }
  Behavior on accentInk { TextTint {} }
  Behavior on surfaceInk { TextTint {} }
  Behavior on urgent { Tint {} }
  Behavior on card { TextTint {} }
  Behavior on cardBorder { TextTint {} }
  Behavior on cardInk { TextTint {} }
}
