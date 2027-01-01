const assert = require("node:assert/strict")
const fs = require("node:fs")
const vm = require("node:vm")
function load(file,names) {
  const source = fs.readFileSync(file,"utf8")
  return vm.runInNewContext(source + "\n;({" + names + "})")
}
const o = load("Options.js","resolve,parse,blank,defaults,validOptions,ids,duration")
const m = load("WorkspaceModel.js","group,visibleApps,slots,menuRows")
const catalog = load("settings/Catalog.js","sections,presets")
const keys = new Set(catalog.sections.flat().map(row=>row[0]))
keys.add("language")
assert.deepEqual([...keys].sort(),Object.keys(o.defaults()).sort())
for (const [label,,,options] of catalog.presets) assert.ok(o.validOptions(options),label)
const cfg=o.blank()
cfg.presets.undefined={maxIcons:1}
cfg.screens["DP-2"]="undefined"
cfg.values={language:"en", autoCheck:false}
assert.equal(o.resolve({dynamic:true},cfg,"DP-1").display,"dynamic")
assert.equal(o.resolve({maxIcons:4},cfg,"DP-1").maxIcons,4)
assert.equal(o.resolve({maxIcons:4},cfg,"DP-2").maxIcons,1)
assert.equal(o.resolve({},cfg,"DP-2").language,"en")
assert.equal(o.duration({motion:"off"},175,"themeMs"),0)
assert.ok(o.parse(JSON.stringify(cfg)))
for (const bad of [{maxIcons:0},{dynamic:true},{accent:"red"},{motion:"3"},{hoverMenu:"false"}])
  assert.equal(o.parse(JSON.stringify({...cfg,values:bad})),null)
assert.equal(o.parse(JSON.stringify({...cfg,screens:{a:"unknown"}})),null)
assert.equal(o.parse(JSON.stringify({...cfg,rules:{app:{policy:"hide",icon:"http://x"}}})),null)
assert.equal(o.parse("{"),null)
const dynamic={...o.defaults(),display:"dynamic"}
assert.deepEqual([...o.ids(dynamic,10,12,new Map([[14,true],[15,false]]),[3,1])],[11,12,14,1,3])
const rows=[1,2,3].map(n=>({address:String(n),wayland:{appId:n===2?"other":"test"}}))
const label='<img src="https://invalid.example">'
const apps=m.group(rows,id=>({id,name:label}))
assert.equal(m.menuRows(apps)[0].appName,label)
assert.equal(m.visibleApps(apps,{test:{policy:"hide"}},null,false).length,1)
assert.equal(m.visibleApps(apps,{},rows[1],true)[0].id,"other")
assert.equal(m.visibleApps(apps,{},null,false).length,3)
for(const file of [...fs.readdirSync("."),...fs.readdirSync("settings").map(f=>"settings/"+f)]) {
  if(!file.endsWith(".qml"))continue
  for (const match of fs.readFileSync(file,"utf8").matchAll(/\bText\s*\{([^{}]*)/g))
    assert.match(match[1],/textFormat:\s*Text\.PlainText/,file)
}
for(let n=1;n<=10;n++) for(let cap=1;cap<=5;cap++) for(let b=0;b<=60;b++) {
  const counts=Array.from({length:n},(_,i)=>(i*7+b)%11)
  const result=m.slots(counts,b,cap,n-1)
  assert.ok(result.every((v,i)=>v>=0 && v<=Math.min(counts[i],cap+1)))
  assert.equal(result.reduce((a,v)=>a+v,0),Math.min(b,counts.reduce((a,v)=>a+Math.min(v,cap+1),0)))
}
console.log("Profiles, migration, rendering safety, grouping and 3050 allocations passed")
