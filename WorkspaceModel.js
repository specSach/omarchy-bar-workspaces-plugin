// Index the extra identifiers used by Omarchy web apps and terminal launchers.
function aliases(entries) {
  const index = new Map()
  for (const entry of entries) {
    const cls = entry.startupClass || ""
    if (cls) index.set(cls, entry)
    if (cls.startsWith("chrome-") && cls.includes("__"))
      index.set(cls.split("__")[0] + "__", entry)
    const flag = /(?:^|\s)--app-id=([^\s]+)/.exec(entry.execString || "")
    if (flag) index.set(flag[1], entry)
    if (entry.runInTerminal && entry.command && entry.command.length)
      index.set("org.omarchy." + entry.command[0].split("/").pop(), entry)
  }
  return index
}

function group(windows, lookup) {
  if (!windows.length) return []
  const apps = new Map()
  for (const window of windows) {
    if (!window) continue
    const surface = window.wayland
    if (surface && surface.parent) continue
    const id = (surface && surface.appId) || (window.lastIpcObject || {}).class || ""
    const entry = id ? lookup(id) : null
    const key = (entry && entry.id) || id || window.address
    if (apps.has(key)) {
      apps.get(key).windows.push(window)
    } else {
      apps.set(key, {
        name: (entry && entry.name) || id || "◇",
        icon: (entry && entry.icon) || "",
        id: id,
        key: key,
        windows: [window]
      })
    }
  }
  return Array.from(apps.values())
}

function nextWindow(windows, active, steps) {
  const n = windows.length
  if (!n) return null
  const i = windows.indexOf(active)
  return windows[i < 0 ? 0 : ((i + steps) % n + n) % n]
}

function addressOf(window) {
  const address = String(window && window.address || "").replace(/^0x/i, "")
  return /^[a-f0-9]+$/i.test(address) ? "address:0x" + address : ""
}

// Recheck the live objects at dispatch time, including on undo. An address
// alone can belong to a different window after the original client closed.
function moves(plan,live,targets) {
  const destinations=new Set(targets.map(d=>d.id))
  const current=new Set(live)
  return plan.filter(({win,from,to})=>{
    if (!current.has(win) || !addressOf(win) || win.workspace?.id!==from ||
        from===to || !destinations.has(to) || !destinations.has(from) ||
        win.lastIpcObject?.pinned || win.wayland?.parent) return false
    current.delete(win)
    return true
  })
}

// Keep delegates alive while they fade. Only plain strings are retained for
// the outgoing tile; a closed Hyprland window must never be dereferenced.
function syncTiles(model, apps, capacity, maxIcons, overflow = true, ordered=false) {
  if (!model.count && (!capacity || !apps.length)) return
  const count = Math.min(maxIcons, overflow && apps.length > capacity ? Math.max(1, capacity - 1) : apps.length, capacity)
  const tiles = apps.slice(0, count).map(a => ({
    uid: "app:" + a.key, appId: a.id, iconName: a.icon, label: a.name, badge: false, leaving: false
  }))
  if (overflow && capacity > count && apps.length > count)
    tiles.push({ uid: "more", appId: "", iconName: "", label: "+" + (apps.length - count), badge: true, leaving: false })

  const desired = new Map(tiles.map(tile => [tile.uid, tile]))
  for (let i = 0; i < model.count; i++) {
    const current = model.get(i)
    const tile = desired.get(current.uid)
    if (tile) {
      // Another window of the same app changes the menu, not the tile.
      if (current.leaving || current.label !== tile.label ||
          current.iconName !== tile.iconName || current.appId !== tile.appId)
        model.set(i, tile)
      desired.delete(tile.uid)
    } else if (!current.leaving) {
      model.setProperty(i, "leaving", true)
    }
  }
  // Insert before a retained +N badge. Opening/closing another app must
  // never reorder surviving icons, even when the compositor reorders clients.
  let end = model.count
  if (end && model.get(end - 1).badge) end--
  for (const tile of desired.values()) model.insert(end++, tile)
  if (ordered) {
    // Keep outgoing slots in place until their width reaches zero. Moving a
    // survivor across one would skip the whole collapse in a single frame.
    let slot = 0
    for (const tile of tiles) {
      while (slot < model.count && model.get(slot).leaving) slot++
      for (let j=slot;j<model.count;j++) if (model.get(j).uid===tile.uid) {
        if (j!==slot) model.move(j,slot,1)
        break
      }
      slot++
    }
  }
}

// Give each workspace a first slot before spending space on second icons.
// The last slot doubles as a +N badge when there is overflow.
function slots(counts, budget, maxIcons, active) {
  const result = counts.map(() => 0)
  const order = counts.map((_, i) => i)
  if (active > 0 && active < counts.length) order.unshift(order.splice(active, 1)[0])
  for (let pass = 0; pass <= maxIcons && budget > 0; pass++) {
    for (const i of order) {
      if (budget <= 0) break
      if (counts[i] <= pass) continue
      result[i]++
      budget--
    }
  }
  return result
}

// Patch by identity instead of resetting Repeater/ListView. In particular a
// title change must not recreate icons or reset a scrolled window list.
function reconcile(model, rows) {
  const keys = new Set(rows.map(row => row.uid))
  for (let i = model.count - 1; i >= 0; i--)
    if (!keys.has(model.get(i).uid)) model.remove(i)
  for (let i = 0; i < rows.length; i++) {
    const row = rows[i]
    if (i === model.count) { model.append(row); continue }
    if (model.get(i).uid !== row.uid) {
      let j = i + 1
      while (j < model.count && model.get(j).uid !== row.uid) j++
      if (j === model.count) { model.insert(i, row); continue }
      model.move(j, i, 1)
    }
    const old = model.get(i)
    for (const key in row)
      if (old[key] !== row[key]) model.setProperty(i, key, row[key])
  }
}

// Only retain display data during removal. Never keep a dead client in QML.
function split(apps) {
  const result = []
  for (const app of apps)
    for (const win of app.windows)
      if (win) result.push(Object.assign({},app,{key:app.key+":"+addressOf(win),windows:[win]}))
  return result
}

function visibleApps(apps, rules, active, grouped) {
  const list = grouped ? apps : split(apps)
  const pinned = [], normal = []
  for (const app of list) {
    const policy = rules[app.id]?.policy
    if (policy === "hide") continue
    if (active && app.windows.includes(active)) pinned.unshift(app)
    else if (policy === "pin") pinned.push(app)
    else normal.push(app)
  }
  return pinned.concat(normal)
}

function masked(o,rules,id) {
  return o.privacy==="apps" || o.privacy==="full" || (o.privacy==="selective" && rules[id]?.private===true)
}
function titles(o) { return !o.privateTitles && !["titles","apps","full"].includes(o.privacy) }
function tiles(apps,o,data,active,opening) {
  const list=apps.filter(a=>!masked(o,data.rules,a.id))
  if (o.sort==="alphabet") list.sort((a,b)=>a.name.localeCompare(b.name))
  if (o.sort==="opened") list.sort((a,b)=>opening.indexOf(a.windows[0])-opening.indexOf(b.windows[0]))
  if (o.sort==="manual") {
    const rank=a=>data.order.includes(a.id)?data.order.indexOf(a.id):999
    list.sort((a,b)=>rank(a)-rank(b))
  }
  if (o.sort==="position") {
    const pos=a=>a.windows[0]?.lastIpcObject?.at||[0,0]
    list.sort((a,b)=>pos(a)[0]-pos(b)[0] || pos(a)[1]-pos(b)[1])
  }
  return visibleApps(list,data.rules,active,o.group)
}

function layout(apps) {
  const boxes=[]
  let l=Infinity, t=Infinity, r=-Infinity, b=-Infinity
  for (const app of apps) for (const w of app.windows) {
    const c=w?.lastIpcObject
    if (!c?.at || !c.size || c.hidden || c.mapped===false) continue
    const [x,y]=c.at, [width,height]=c.size
    if (![x,y,width,height].every(Number.isFinite) || width<=0 || height<=0) continue
    l=Math.min(l,x); t=Math.min(t,y); r=Math.max(r,x+width); b=Math.max(b,y+height)
    boxes.push({uid:addressOf(w),app,x,y,width,height,floating:!!c.floating})
    if (boxes.length>=64) return []
  }
  return boxes.sort((a,b)=>Number(a.floating)-Number(b.floating)).map(box=>Object.assign({},box,{
    x:(box.x-l)/(r-l),y:(box.y-t)/(b-t),width:box.width/(r-l),height:box.height/(b-t)
  }))
}

function menuRows(apps) {
  const rows = []
  for (const app of apps) {
    let first = true
    for (const win of app.windows) {
      const uid = addressOf(win)
      if (!uid) continue
      rows.push({uid, first, appId: app.id, iconName: app.icon, appName: app.name,
        total: app.windows.length})
      first = false
    }
  }
  return rows
}
