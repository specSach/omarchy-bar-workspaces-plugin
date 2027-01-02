const assert = require("node:assert/strict")
const fs = require("node:fs")
const vm = require("node:vm")
function load(file,names) {
  const source = fs.readFileSync(file,"utf8")
  return vm.runInNewContext(source + "\n;({" + names + "})")
}
const o = load("Options.js","resolve,parse,blank,defaults,validOptions,ids,duration,enums")
const m = load("WorkspaceModel.js","group,visibleApps,slots,menuRows,layout,masked,titles,tiles,moves,syncTiles")
const catalog = load("settings/Catalog.js","sections,presets,search,visible,rows,categories,simpleKeys,navigation")
const keys = new Set(catalog.sections.flat().map(row=>row[0]))
keys.add("language")
assert.deepEqual([...keys].sort(),Object.keys(o.defaults()).sort())
assert.equal(catalog.categories.length,6)
assert.equal(catalog.rows(catalog.simpleKeys).length,7)
assert.deepEqual([...catalog.navigation].sort((a,b)=>a-b),[0,1,2,3,4,5,6,7,11,13,14,15,16])
for (const [k,,,ru,en] of catalog.sections.flat()) if (k in o.enums) {
  for (const labels of [ru,en]) assert.equal(labels.split("|").length,o.enums[k].length,k)
}
for(const motion of ["system","smooth","fast","eco","off","custom","subtle","flow"]) {
  assert.ok(o.validOptions({motion}))
  assert.ok(o.duration({...o.defaults(),motion},200,"moveMs")<300)
}
assert.equal(o.duration({motion:"subtle"},200,"moveMs"),0)
assert.equal(catalog.visible("iconSize",{...o.defaults(),icons:"none"}),false)
assert.equal(catalog.visible("cardStyle",{...o.defaults(),privacy:"full"}),false)
assert.equal(catalog.visible("privacy",{...o.defaults(),privacy:"full"}),true)
for (const [label,,,options] of catalog.presets) assert.ok(o.validOptions(options),label)
assert.equal(catalog.search("маленькие иконки")[0][0],"iconSize")
assert.equal(catalog.search("тормозит")[0][0],"motion")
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
const old = {schema:1,values:{style:"connected",autoCheck:false,display:"dynamic",spare:false},rules:{},presets:{},screens:{}}
const migrated=o.parse(JSON.stringify(old))
assert.equal(migrated.values.autoCheck,false)
assert.equal(migrated.values.spare,false)
assert.equal(migrated.parts.length,5)
assert.equal(o.parse(JSON.stringify({...old,order:["app","app"]})),null)
assert.equal(o.parse(JSON.stringify({...old,favorites:["missing"]})),null)
assert.equal(o.parse(JSON.stringify({...old,automatic:{battery:"gone"}})),null)
const job={id:"org.example.App",slot:2,screen:"DP-1"}
const plan={...old,flows:{work:{profile:"",apps:[job]}}}
assert.ok(o.parse(JSON.stringify(plan)))
for (const item of [{...job,slot:0},{...job,id:"../tool"},{...job,slot:"10"},{...job,screen:"__proto__"}]) {
  plan.flows.work.apps=[item]
  assert.equal(o.parse(JSON.stringify(plan)),null)
}
assert.equal(o.parse(JSON.stringify({...old,rules:{sample:{policy:"normal",icon:"",slot:11}}})),null)
const client={address:"01ff",workspace:{id:1}}
const pendingMove={win:client,from:1,to:11}
const screens=[{id:1},{id:11}]
assert.equal(m.moves([pendingMove,pendingMove],[client],screens).length,1)
assert.equal(m.moves([pendingMove],[{...client}],screens).length,0) // address reused
assert.equal(m.moves([pendingMove],[client],[screens[0]]).length,0) // unplugged
client.workspace.id=2
assert.equal(m.moves([pendingMove],[client],screens).length,0) // manual move since confirmation
client.workspace.id=1
client.lastIpcObject={pinned:true}
assert.equal(m.moves([pendingMove],[client],screens).length,0)
const dynamic={...o.defaults(),display:"dynamic"}
assert.deepEqual([...o.ids(dynamic,10,12,new Map([[14,true],[15,false]]),[3,1])],[11,12,14,1,3])
for (const empty of ["dot","dash"]) for (const spare of [true,false]) {
  const marked={...dynamic,empty,count:3,spare}
  assert.deepEqual([...o.ids(marked,10,16,new Map([[19,true]]),[1])],[11,12,13,16,19,1])
  assert.equal(catalog.visible("count",marked),true)
  assert.equal(catalog.visible("spare",marked),false)
}
assert.deepEqual([...o.ids({...dynamic,spare:false},0,6,new Map([[8,true]]),[])],[6,8])
const rows=[1,2,3].map(n=>({address:String(n),wayland:{appId:n===2?"other":"test"}}))
const label='<img src="https://invalid.example">'
const apps=m.group(rows,id=>({id,name:label}))
assert.equal(m.menuRows(apps)[0].appName,label)
assert.equal(m.visibleApps(apps,{test:{policy:"hide"}},null,false).length,1)
assert.equal(m.visibleApps(apps,{},rows[1],true)[0].id,"other")
assert.equal(m.visibleApps(apps,{},null,false).length,3)
const rules={test:{private:true}}
assert.equal(m.masked({privacy:"selective"},rules,"test"),true)
assert.equal(m.masked({privacy:"selective"},rules,"other"),false)
assert.equal(m.titles({privacy:"apps"}),false)
assert.equal(m.titles({privacy:"normal",privateTitles:true}),false)
assert.equal(m.tiles(apps,{privacy:"full",group:true},{rules},null,[]).length,0)
assert.equal(m.tiles(apps,{sort:"manual",group:true},{rules,order:["other"]},null,[])[0].id,"other")
// A position-sorted strip must close the hole left by a departing window
// gradually. A model move across that hole causes a one-frame jump.
const slots=[]
const model={
  get count(){return slots.length},
  get:i=>slots[i],
  set:(i,v)=>slots[i]=v,
  setProperty:(i,k,v)=>slots[i][k]=v,
  insert:(i,v)=>slots.splice(i,0,v),
  move:(i,j,n)=>slots.splice(j,0,...slots.splice(i,n))
}
const sync=keys=>m.syncTiles(model,keys.map(key=>({key,id:key,name:key,icon:key})),3,3,true,true)
sync(["a","b","c"])
const last=slots[2]
sync(["a","c"])
assert.equal(slots[1].leaving,true)
assert.equal(slots[2],last)
sync(["c","a","b"])
assert.deepEqual(slots.map(s=>s.appId),["c","a","b"])
assert.ok(slots.every(s=>!s.leaving))
rows[0].lastIpcObject={at:[-1500,20],size:[800,600]}
rows[1].lastIpcObject={at:[-700,20],size:[800,600]}
rows[2].lastIpcObject={at:[0,0],size:[0,0]}
const layout=m.layout(apps)
assert.equal(layout.length,2)
assert.equal(layout[0].width,0.5)
assert.equal(layout[1].x,0.5)
assert.ok(layout.every(b=>b.y===0 && b.height===1))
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
