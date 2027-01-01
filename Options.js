// Only data needed by the running bar. The editor and its catalogs load on demand.
const enums = {
  style: ["classic","minimal","soft","outline","compact","connected","numbers","icons"],
  colors: ["system","accent","custom"], display: ["standard","dynamic","fixed"],
  numbers: ["always","active","empty"], empty: ["dim","show","hide","dot","dash"],
  icons: ["all","active","none"], motion: ["flow","system","subtle","off","custom","smooth","fast","eco"],
  activeClick: ["layout","menu","none"], iconClick: ["cycle","focus","menu","none"],
  rightClick: ["menu","settings","none","actions","profiles","search"], numberClick: ["focus","menu","none"],
  sort:["stable","opened","alphabet","position","manual"],
  privacy:["normal","titles","apps","selective","full"],
  cardStyle:["classic","compact","detailed","grid","map"],
  language: ["ru","en"], hints:["brief","full","off"]
}
const ranges = {
  iconSize:[14,10,22], fontSize:[12,9,18], height:[20,16,32], gap:[5,0,16],
  iconGap:[3,0,12], padding:[4,0,12], radius:[100,0,100], border:[0,0,3],
  opacity:[100,0,100], hoverScale:[104,100,115], count:[5,1,10], maxWidth:[0,0,50],
  maxIcons:[3,1,5], enterDelay:[420,0,1200], leaveDelay:[230,50,1000],
  cardWidth:[288,250,520], cardRows:[7,2,16], cardIcon:[24,14,32],
  sensitivity:[100,25,200], threshold:[5,2,18], themeMs:[250,0,295],
  showMs:[200,0,295], hideMs:[150,0,295], switchMs:[145,0,295], hoverMs:[120,0,295], moveMs:[200,0,295]
}
const flags = {
  spare:true,ten:false,fixedWidth:false,group:true,overflow:true,appCount:false,activeFirst:false,
  hoverMenu:true,groupMenu:true,showLayout:true,showCount:true,highlight:true,privateTitles:false,
  closeButton:false,dragWindows:true,middleMove:true,shiftWheel:true,scroll:true,invert:false,
  dragPreview:true,autoCheck:true,rememberPage:false,showNumber:true,showMap:false,showTools:false,showHints:false
}
const paints = ["accent","surface","emptyColor","textColor","hoverColor","urgentColor","paper","dropColor","card","cardBorder"]
function defaults() {
  const out = Object.assign({}, flags)
  for (const k in ranges) out[k] = ranges[k][0]
  for (const k in enums) out[k] = enums[k][0]
  for (const k of paints) out[k] = ""
  return out
}
function object(v) { return !!v && typeof v === "object" && !Array.isArray(v) }
function name(v) {
  return typeof v === "string" && v.trim().length && v.length <= 128 &&
    !/[\x00-\x1f]/.test(v) && !(v in Object.prototype)
}
function valid(key,v) {
  if (!name(key)) return false
  if (key in flags) return typeof v === "boolean"
  if (key in enums) return enums[key].includes(v)
  if (key in ranges) return Number.isInteger(v) && v >= ranges[key][1] && v <= ranges[key][2]
  return paints.includes(key) && typeof v === "string" && (!v || /^#(?:[0-9a-f]{2})?[0-9a-f]{6}$/i.test(v))
}
function validOptions(o) { return object(o) && Object.keys(o).every(k => valid(k,o[k])) }
const globalKeys=["language","autoCheck","rememberPage","hints"]
function profile(values) {
  const copy=Object.assign({},values)
  for (const key of globalKeys) delete copy[key]
  return copy
}
function blank() {
  return {schema:1,values:{},presets:{},screens:{},rules:{},favorites:[],swatches:[],favoriteIcons:[],
    parts:["heading","map","windows","actions","hint"],order:[],automatic:{},flows:{}}
}
function slot(n) { return Number.isInteger(n) && n>=1 && n<=10 }
function launchable(id) { return name(id) && !/[\/\\]/.test(id) }
function target(a) { return slot(a.slot) && (a.screen==="" || name(a.screen)) }
function workflows(data) {
  if (!object(data.automatic) || !object(data.flows) || Object.keys(data.flows).length>20 || Object.keys(data.automatic).length>32) return false
  for (const k in data.automatic) {
    const p=data.automatic[k]
    if (!name(p) || !(p in data.presets) || !(["fullscreen","external","internal","battery","saver","ac"].includes(k) ||
      (k.startsWith("app:") && name(k.slice(4))))) return false
  }
  for (const k in data.flows) {
    const f=data.flows[k]
    if (!name(k) || !object(f) || (f.profile!=="" && (!name(f.profile) || !(f.profile in data.presets))) ||
        !Array.isArray(f.apps) || f.apps.length>24 || !f.apps.every(a=>object(a) && launchable(a.id) && target(a)) ||
        new Set(f.apps.map(a=>a.id)).size!==f.apps.length) return false
  }
  return true
}
function route(v) {
  return (!("slot" in v) || slot(v.slot) || v.slot===0) &&
    (!("screen" in v) || v.screen==="" || name(v.screen)) &&
    (!("follow" in v) || typeof v.follow==="boolean") &&
    (!("pinSlot" in v) || v.pinSlot===0 || (slot(v.pinSlot) && launchable(v.desktop))) &&
    (!("pinScreen" in v) || name(v.pinScreen)) &&
    (!("desktop" in v) || launchable(v.desktop)) &&
    (!("except" in v) || v.except==="" || name(v.except))
}
function unique(items,max,valid) {
  return Array.isArray(items) && items.length<=max && new Set(items).size===items.length && items.every(valid)
}
function parse(text) {
  if (!text) return blank()
  if (text.length > 131072) return null
  try {
    const raw=JSON.parse(text)
    if (!object(raw) || raw.schema!==1 || !validOptions(raw.values) || !object(raw.presets) ||
        !object(raw.screens) || !object(raw.rules) || Object.keys(raw).some(k=>!name(k))) return null
    const data=Object.assign(blank(),raw)
    if (!unique(data.parts,5,k=>blank().parts.includes(k)) || data.parts.length!==5 ||
        !unique(data.order,128,name)) return null
    if (!unique(data.favorites,32,k=>name(k) && k!=="language" && k in defaults()) ||
        !unique(data.swatches,16,v=>!!v && valid("accent",v)) ||
        !unique(data.favoriteIcons,64,v=>name(v) && /^[a-zA-Z0-9._+-]+$/.test(v))) return null
    for (const group of ["presets","screens","rules"]) {
      const bag = data[group]
      if (!object(bag) || Object.keys(bag).length > (group === "rules" ? 128 : 40)) return null
      for (const k in bag) {
        const v = bag[k]
        if (!name(k)) return null
        if (group === "presets" && !validOptions(v)) return null
        if (group === "screens" && (!name(v) || !(v in data.presets))) return null
        if (group === "rules" && (!object(v) || !route(v) || !["normal","hide","pin"].includes(v.policy) ||
            ("private" in v && typeof v.private!=="boolean") ||
            typeof v.icon !== "string" || !/^[a-zA-Z0-9._+-]{0,128}$/.test(v.icon))) return null
      }
    }
    return workflows(data)?data:null
  } catch (_) { return null }
}
function resolve(settings,data,screen) {
  const base = defaults()
  for (const k of Object.keys(settings || {}))
    if (valid(k,settings[k])) base[k] = settings[k]
  if (settings?.dynamic === true && !valid("display",settings?.display)) base.display = "dynamic"
  Object.assign(base,data.values)
  const profile = data.screens[screen] ? data.presets[data.screens[screen]] : null
  if (profile) {
    for (const k in profile) if (!globalKeys.includes(k)) base[k]=profile[k]
  }
  return base
}
function duration(o,ms,key) {
  if (o.motion === "off") return 0
  if (o.motion === "subtle") return key==="moveMs" ? 0 : Math.min(115,ms)
  if (o.motion === "flow") return key==="switchMs"?180:key==="moveMs"?235:ms
  if (o.motion === "eco") return key === "switchMs" ? 80 : 0
  if (o.motion === "fast") return Math.round(ms * 0.6)
  if (o.motion === "smooth") return Math.min(295,Math.round(ms * 1.22))
  return o.motion === "custom" && key ? o[key] : ms
}
function markers(o) { return o.empty==="dot" || o.empty==="dash" }
function ids(o,base,active,own,guests) {
  const result = []
  const marked=markers(o)
  for (let i=1;i<=10;i++) {
    const id = base+i
    if (id === active || own.get(id) || (marked && i<=o.count) || (o.empty !== "hide" && o.display !== "dynamic" &&
        (i <= o.count || (o.display === "standard" && own.has(id))))) result.push(id)
  }
  if (o.display === "dynamic" && o.spare && !marked) {
    for (let n=base+1;n<=base+10;n++) if (!result.includes(n)) { result.push(n); break }
  }
  return result.sort((a,b)=>a-b).concat(guests.sort((a,b)=>a-b))
}
