import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Omarchy renders each SVG in place, then publishes two revisions. Never
// refresh from the palette change itself: the new SVGs may not exist yet.
Scope {
  id: theme
  readonly property string home: Quickshell.env("HOME")
  readonly property string state: home + "/.local/state/omarchy/current"
  readonly property string links: (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share")
                                  + "/icons/hicolor/scalable/apps"
  property string requestedLinks: ""
  property string requestedDraw: ""
  property var catalog: null

  // Publish paths and revision together. In particular, switching back from
  // Original must never expose an SVG URL with the previous set's cache key.
  function publish(paths) {
    catalog = {paths: paths, links: requestedLinks, draw: requestedDraw, resolved: new Map()}
  }

  function update(text) {
    const match = /^(\d{1,24})(?:\s+(\d{1,24}))?$/.exec(text.trim())
    // A writer may have truncated the file but not published the new
    // numbers yet. Keep the last complete frame; allow native icons at boot.
    if (!match) {
      if (!catalog && !scan.running) publish(new Set())
      return
    }
    requestedDraw = match[1]
    requestedLinks = match[2] || match[1]
    if (catalog && catalog.links === requestedLinks) {
      if (catalog.draw !== requestedDraw) publish(catalog.paths)
    } else if (!scan.running) scan.startScan()
  }

  FileView {
    path: theme.state + "/icons.revision"
    watchChanges: true
    preload: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: theme.update(text())
    onLoadFailed: if (!theme.catalog && !scan.running) theme.publish(new Set())
  }

  // Only inspect links in the one user directory Omarchy manages, at
  // startup or when links change. Respect custom files shadowing the set.
  Process {
    id: scan
    property string generation
    function startScan() {
      generation = theme.requestedLinks
      running = true
    }
    command: ["find", theme.links, "-maxdepth", "1", "-type", "l",
              "-name", "*.svg", "-printf", "%f\\0%l\\0"]
    stdout: StdioCollector { id: listing }
    onExited: code => {
      if (generation !== theme.requestedLinks) {
        Qt.callLater(scan.startScan)
        return
      }
      const entries = code === 0 ? listing.text.split("\0") : []
      // Only retain basenames. Most icons in a pack are never requested.
      const index = new Set()
      for (let i = 0; i + 1 < entries.length; i += 2) {
        const file = entries[i]
        if (entries[i + 1] === theme.state + "/icons/" + file)
          index.add(file.slice(0, -4))
      }
      theme.publish(index)
    }
  }

  function iconFor(app) {
    if (!app || !catalog) return ""
    const key = (app.icon || "") + "\0" + app.id
    const cache = catalog.resolved
    if (cache.has(key)) return cache.get(key)
    const url = resolveIcon(app)
    if (url) {
      if (cache.size >= 64) cache.delete(cache.keys().next().value)
      cache.set(key, url)
    }
    return url
  }

  function resolveIcon(app) {
    const paths = catalog.paths
    const icon = app.icon || ""
    if (icon.startsWith("/")) {
      const url = Util.fileUrl(icon)
      const name = icon.split("/").pop().replace(/\.svg$/, "")
      const generated = icon.startsWith(state + "/icons/") && icon.endsWith(".svg")
      if (paths.has(name) && (icon === links + "/" + name + ".svg" || generated))
        return Util.fileUrl(links + "/" + name + ".svg") + "?theme=" + catalog.draw
      return generated ? Quickshell.iconPath(name, true) : url
    }
    for (const name of [icon, app.id, app.id.split(".").pop()]) {
      if (!name || name.includes("/") || name.includes(":")) continue
      const stem = name.replace(/\.svg$/, "")
      if (paths.has(stem)) return Util.fileUrl(links + "/" + stem + ".svg") + "?theme=" + catalog.draw
      const path = Quickshell.iconPath(name, true)
      if (path) return path
    }
    return ""
  }
}
