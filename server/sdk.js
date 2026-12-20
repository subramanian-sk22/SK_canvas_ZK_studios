'use strict'
const engine=typeof module!=='undefined'?require('./core'):{validate,starter,pack,addPack,checkPack,web,dart}
const styleKeys=['fill','ink','font','radius','shape','look','align','points']
function styleOf(b){return Object.fromEntries(styleKeys.filter(k=>b[k]!==undefined).map(k=>[k,b[k]]))}
function styleLayer(b,style){
 const out={...b,...styleOf(style)}
 if(out.shape==='Circle')out.h=out.w
 return out
}
function checkKit(input){
 if(input?.format!=='bogan-kit-1'||typeof input.name!=='string'||!input.name.trim()||input.name.length>70||typeof input.version!=='string'||!/^\d{1,5}\.\d{1,5}\.\d{1,5}$/.test(input.version))throw Error('Choose a kit name and a version such as 1.0.0.')
 const {name,version,format}=input
 const items=input.items||[],styles=input.styles||[]
 if(!Array.isArray(items)||!Array.isArray(styles)||items.length+styles.length<1||items.length+styles.length>100)throw Error('A kit needs 1–100 components or styles.')
 const theme=input.theme
 if(theme&&(!Array.isArray(theme)||theme.length!==4||theme.some(x=>typeof x!=='string'||!/^#[a-f0-9]{6}$/i.test(x))))throw Error('Invalid palette.')
 const checked=styles.map(v=>{
 const clean=styleOf(v)
 const demo=engine.starter();demo.blocks=[styleLayer(demo.blocks[0],clean)];engine.validate(demo)
 return clean
 })
 return {format,name:name.trim(),version,items:items.map(engine.checkPack),styles:checked,...(theme?{theme}:{})}
}
function makeKit(name,version,items,styles=[],theme){return checkKit({format:'bogan-kit-1',name,version,items,styles,theme})}
function palette(project,colors){
 const q=structuredClone(project)
 const [accent,ink,surface,onAccent]=colors
 for(const b of q.blocks){
 if(b.type==='Button'||b.type==='Shape'){b.fill=accent;b.ink=['Solid','Raised'].includes(b.look)?onAccent:accent}
 else{b.ink=ink;b.fill=surface}
 }
 return engine.validate(q)
}
function insertKit(project,kit){
 const q=checkKit(kit)
 let out=project
 for(const item of q.items){
 out=engine.addPack(out,item)
 const b=out.blocks.at(-1);b.x=item.block.x;b.y=item.block.y
 }
 return engine.validate(out)
}
function adapters(project,custom={}){
 const doc=engine.validate(structuredClone(project))
 return {html:()=>engine.web(doc,'HTML'),react:()=>engine.web(doc,'React'),vue:()=>engine.web(doc,'Vue'),flutter:()=>engine.dart(doc),
 ...Object.fromEntries(Object.entries(custom).map(([k,render])=>[k,()=>render(structuredClone(doc))]))}
}
if(typeof module!=='undefined')module.exports={checkKit,makeKit,insertKit,styleOf,styleLayer,palette,adapters,engine}
