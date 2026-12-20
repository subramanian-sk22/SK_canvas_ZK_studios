const icons={None:'',Settings:'⚙︎',Home:'⌂',Add:'＋',Save:'💾',Favorite:'♥',Search:'🔍',Back:'←',Next:'→',Play:'▶',Menu:'☰',Close:'×',Star:'★',Edit:'✎',Download:'↓'}
const types=['Button','Heading','Text','Card','Field','Shape','Space']
const polygons={
 Diamond:[[50,0],[100,50],[50,100],[0,50]],
 Hexagon:[[20,0],[80,0],[100,50],[80,100],[20,100],[0,50]],
 Triangle:[[50,0],[100,100],[0,100]],
 Star:[[50,0],[62,35],[100,36],[70,59],[81,100],[50,76],[19,100],[30,59],[0,36],[38,35]],
 Arrow:[[0,25],[60,25],[60,0],[100,50],[60,100],[60,75],[0,75]]}
const shapes=['Box','Rounded','Circle','Oval','Pill',...Object.keys(polygons),'Custom']
const defaultPoints='0,0 80,0 100,50 80,100 0,100 15,50'
function points(b){
 if(b.shape!=='Custom')return polygons[b.shape]
 if(typeof b.points!=='string')throw Error('Enter custom points.')
 const pairs=b.points.trim().split(/\s+/).map(pair=>pair.split(','))
 if(pairs.length<3||pairs.length>200||pairs.some(pair=>pair.length!==2||pair.some(n=>!/^\d+(\.\d+)?$/.test(n)||Number(n)>100)))throw Error('Use 3–200 X,Y pairs from 0 to 100. Example: 50,0 100,100 0,100')
 return pairs.map(pair=>pair.map(Number))
}
const looks=['Solid','Outline','Tinted','Text','Raised']
const templates={
 Button:['Continue',132,48,15,'Rounded','#5542ce','#ffffff','Solid'],
 Heading:['New heading',290,52,30,'Box','#ffffff','#191834','Text'],
 Text:['Write something here',260,54,16,'Box','#ffffff','#565772','Text'],
 Card:['Your card',280,110,17,'Rounded','#eeebff','#262449','Solid'],
 Field:['Your name',270,50,16,'Rounded','#ffffff','#36324a','Outline'],
 Shape:['',96,96,16,'Circle','#ffba66','#242039','Solid'],
 Space:['',96,32,14,'Box','#ded9ff','#242039','Text']}
function block(type,text,x=24,y=24,options={}){
 const [label,w,h,font,shape,fill,ink,look]=templates[type]
 return {type,points:defaultPoints,text:text??label,x,y,w,h,font,shape,fill,ink,look,radius:14,icon:'None',only:false,align:['Button','Shape'].includes(type)?'center':'left',message:'Button tapped',...options}
}
function starter(){
 return {version:3,name:'Study room',width:390,height:660,blocks:[
 block('Shape','',24,32,{w:44,h:44,icon:'Star',font:21}),
 block('Button','Settings',318,30,{shape:'Circle',w:48,h:48,icon:'Settings',only:true,font:23,fill:'#efedff',ink:'#5542ce',message:'Settings selected'}),
 block('Text','STUDY ROOM',80,37,{font:13,w:200,h:34,ink:'#5542ce'}),
 block('Heading','Ready to focus?',24,103,{w:342,font:34}),
 block('Text','Choose one goal for the next 25 minutes.',24,160,{w:342,h:48}),
 block('Card','Today’s challenge',24,230,{w:342,h:136,radius:22}),
 block('Shape','',304,246,{shape:'Star',w:40,h:40,fill:'#8069ec'}),
 block('Text','Solve three probability questions.',36,310,{w:310,h:34,font:15}),
 block('Field','My goal',24,392,{w:342,h:54}),
 block('Button','Start session',24,472,{w:198,h:52,icon:'Play',message:'Session started'}),
 block('Button','Later',236,472,{w:130,h:52,look:'Outline',ink:'#5542ce',message:'Maybe later'})]}
}
function migrate(p){
 if(p?.version!==1)return p
 const blocks=[]
 let y=24,width=390
 for(const old of p.blocks){
 let x=24,max=0
 for(const a of old.type==='Buttons'?old.items:[old]){
 const b=block(a.type,a.text,x,y)
 if(a.type==='Button'){
 b.h=({Small:44,Medium:48,Large:56})[a.size]||48
 b.icon=a.icon||'None';b.only=a.only||a.shape==='Circle';b.message=a.message||''
 b.shape=({Square:'Box',Soft:'Rounded'})[a.shape]||a.shape||'Pill'
 b.fill=a.color||p.color;b.look=a.look||'Solid'
 if(!['Raised','Solid'].includes(b.look))b.ink=b.fill
 b.w=b.only?b.h:Math.max(90,a.text.length*9+48)
 }
 blocks.push(b);x+=b.w+10;max=Math.max(max,b.h)
 }
 y+=max+16;width=Math.max(width,x+12)
 }
 return {version:3,name:p.name,width,height:Math.max(y,660),blocks}
}
function validate(raw){
 const p=migrate(raw)
 const num=(n,min=1,max=100000)=>Number.isInteger(n)&&n>=min&&n<=max
 const str=s=>typeof s==='string'&&s.length<=2000
 const color=s=>typeof s==='string'&&/^#[0-9a-f]{6}$/i.test(s)
 if(p?.version!==3||!str(p.name)||!num(p.width)||!num(p.height)||!Array.isArray(p.blocks))throw Error('Check the project name, version and canvas dimensions.')
 if(p.background!=null&&!color(p.background))throw Error('Invalid canvas color.')
 p.blocks.forEach((b,i)=>{
 if(b?.shape==='Custom')points(b)
 if(!b||!types.includes(b.type)||!num(b.x,-100000)||!num(b.y,-100000)||!num(b.w)||!num(b.h)||!num(b.font,1,2000)||!num(b.radius,0)||!color(b.fill)||!color(b.ink)||!shapes.includes(b.shape)||!looks.includes(b.look)||!Object.keys(icons).includes(b.icon)||typeof b.only!=='boolean'||!str(b.text)||!str(b.message)||!['left','center','right'].includes(b.align)||(b.shape==='Circle'&&b.w!==b.h))throw Error('Check layer '+(i+1)+'. Use integer sizes above zero and equal dimensions for circles.')
 })
 return prepare(p)
}
function update(b,key,value){
 b[key]=value
 if(key==='shape'&&value==='Custom'&&!b.points)b.points=defaultPoints
 if(key==='shape'&&b.look==='Text'&&b.shape!=='Box'){b.look='Solid';if(b.fill==='#ffffff')b.fill='#eeebff'}
 if(b.shape==='Circle'){if(key==='h')b.w=b.h;else b.h=b.w}
}
function command(p,s){
 const m=s.trim().match(/^add (\w+)(?:\s+(.*))?$/i),type=types.find(t=>t.toLowerCase()===m?.[1].toLowerCase())
 if(!type)throw Error('Try Add button Save or Add shape.')
 const q=structuredClone(validate(p));q.blocks.push(block(type,m[2],24,24+(q.blocks.length*36)%Math.max(1,q.height-100)));return validate(q)
}
function view(b,assets={}){
 const polygon=points(b),radius=b.shape==='Rounded'?b.radius+'px':b.shape==='Pill'?'99999px':['Circle','Oval'].includes(b.shape)?'50%':'0'
 const bg=b.look==='Text'||b.look==='Outline'?'transparent':b.look==='Tinted'?b.fill+'24':b.fill
 const outline=polygon&&b.look==='Outline'
 const stroke=b.type==='Field'?b.ink:b.fill
 const image=outline?'url("data:image/svg+xml,'+encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="'+b.w+'" height="'+b.h+'" viewBox="0 0 100 100" preserveAspectRatio="none"><polygon points="'+polygon.map(v=>v.join(',')).join(' ')+'" fill="none" stroke="'+stroke+'" stroke-width="3" vector-effect="non-scaling-stroke"/></svg>')+'")':'none'
 const caption=[b.iconId?'':icons[b.icon],b.only?'':b.text].filter(Boolean).join(' ')
 const style={display:'flex',alignItems:'center',justifyContent:{left:'flex-start',center:'center',right:'flex-end'}[b.align],textAlign:b.align,
 width:'100%',height:'100%',margin:'0',padding:b.type==='Card'?'12px':b.type==='Field'?'10px':'0',boxSizing:'border-box',
 fontFamily:b.fontId?'SKCanvas_'+b.fontId+',system-ui,sans-serif':'system-ui,sans-serif',fontWeight:b.type==='Heading'?750:['Button','Card'].includes(b.type)?600:400,fontSize:b.font+'px',lineHeight:'1.2',
 backgroundImage:image,backgroundSize:'100% 100%',border:b.look==='Outline'&&!polygon?'1px solid '+(b.type==='Field'?b.ink:b.fill):'none',color:b.ink,backgroundColor:bg,borderRadius:radius,
 overflow:'hidden',whiteSpace:'pre-wrap',overflowWrap:'anywhere',boxShadow:b.look==='Raised'?'0 4px 10px #15103126':'none',
 clipPath:polygon?'polygon('+polygon.map(([x,y])=>x+'% '+y+'%').join(',')+')':'none',cursor:b.type==='Button'?'pointer':'auto'}
 return {image:assets[b.iconId]?.data,imageSize:Math.min(b.h,b.w,b.only?b.h:Math.round(b.font*1.3)),type:b.type,caption,label:b.text||assets[b.iconId]?.name||b.icon,message:b.message,style,frame:{position:'absolute',left:b.x+'px',top:b.y+'px',width:b.w+'px',height:b.h+'px'}}
}
function decorate(el,a){
 if(!a.image)return
 if(a.type==='Field'){
 el.style.backgroundImage='url("'+a.image+'")';el.style.backgroundSize=a.imageSize+'px';el.style.backgroundRepeat='no-repeat';el.style.backgroundPosition='4px center';el.style.paddingLeft=(a.imageSize+9)+'px'
 }else{
 const img=document.createElement('img');img.src=a.image;img.alt='';img.width=img.height=a.imageSize;img.style.objectFit='contain';img.style.pointerEvents='none';el.prepend(img);el.style.gap='5px'
 }
}
function loadFonts(assets){
 if(!document.fonts)return
 for(const [id,a] of Object.entries(assets))if(a.kind==='font'){
 const family='SKCanvas_'+id
 if([...document.fonts].some(f=>f.family===family))continue
 const f=new FontFace(family,'url("'+a.data+'")')
 document.fonts.add(f);f.load().catch(()=>document.fonts.delete(f))
 }
}
function mount(root,project,onAction){
 loadFonts(project.fonts)
 const canvas=document.createElement('div')
 Object.assign(canvas.style,{position:'relative',width:project.width+'px',height:project.height+'px',background:project.background,overflow:'hidden'})
 project.items.forEach((a,i)=>{
 const layer=document.createElement('div'),el=document.createElement(a.type==='Button'?'button':a.type==='Field'?'input':'div')
 Object.assign(layer.style,a.frame);Object.assign(el.style,a.style)
 if(a.type==='Button'){el.type='button';el.onclick=()=>onAction(a,i);el.title=a.label}
 if(a.type==='Field')el.placeholder=a.caption;else el.textContent=a.caption
 decorate(el,a);el.setAttribute('aria-label',a.label)
 if(!['Button','Field'].includes(a.type))layer.style.pointerEvents='none'
 layer.append(el);canvas.append(layer)
 })
 root.style.overflow='auto';root.replaceChildren(canvas)
}
function web(p,target){
 const data=JSON.stringify({width:p.width,height:p.height,background:p.background||'#ffffff',fonts:Object.fromEntries(Object.entries(p.assets||{}).filter(([id,a])=>a.kind==='font'&&p.blocks.some(b=>b.fontId===id))),items:p.blocks.map(b=>view(b,p.assets))}).replaceAll('<','\\u003c')
 const setup=[loadFonts,decorate,mount].join('\n')+'\nconst project='+data+';\n'
 if(target==='React')return "import React, {useRef,useEffect} from 'react';\n"+setup+
 'export default function SKCanvas({onAction}){const root=useRef(null),cb=useRef(onAction);cb.current=onAction;useEffect(()=>{mount(root.current,project,(a,i)=>cb.current?cb.current(a,i):window.alert(a.message))},[]);return <div ref={root}/>}'
 if(target==='Vue')return '<script setup>\nimport {ref,onMounted} from "vue"\n'+setup+'const root=ref(null),props=defineProps({onAction:Function});onMounted(()=>mount(root.value,project,(a,i)=>props.onAction?props.onAction(a,i):window.alert(a.message)))\n</scr'+'ipt>\n<template><div ref="root"></div></template>'
 return '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>SKCanvas canvas</title><div></div><scr'+'ipt>\n{'+setup+'mount(document.currentScript.previousElementSibling,project,(a,i)=>{if(document.dispatchEvent(new CustomEvent("bogan-action",{detail:{...a,index:i},cancelable:true})))window.alert(a.message)})}\n</scr'+'ipt>'
}
function dart(p){
 p=validate(p)
 const quote=s=>JSON.stringify(s).replaceAll('$','\\$')
 const color=s=>'const Color(0xFF'+s.slice(1)+')'
 const children=p.blocks.map(b=>{
 const {caption,label,imageSize}=view(b,p.assets)
 const textStyle='TextStyle('+(b.fontId?"fontFamily: 'SKCanvas_"+b.fontId+"', ":'')+'fontSize: '+b.font+', color: '+color(b.ink)+', fontWeight: FontWeight.'+(['Button','Heading','Card'].includes(b.type)?'bold':'normal')+')'
 const alignment={left:'centerLeft',right:'centerRight',center:'center'}[b.align]
 const bg=['Text','Outline'].includes(b.look)?'Colors.transparent':color(b.fill)+(b.look==='Tinted'?'.withAlpha(36)':'')
 const radius=b.shape==='Rounded'?b.radius:b.shape==='Pill'?99999:0
 let child=b.type==='Field'?'TextField(textAlign: TextAlign.'+b.align+', style: '+textStyle+', decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, hintText: '+quote(caption)+'))':'Text('+quote(caption)+', textAlign: TextAlign.'+b.align+', style: '+textStyle+')'
 if(b.iconId)child='Row(mainAxisAlignment: MainAxisAlignment.center, children: [Image.memory(base64Decode('+quote(p.assets[b.iconId].data.split(',')[1])+'), width: '+imageSize+', height: '+imageSize+'), Flexible(child: '+child+')])'
 const polygon=points(b)
 const border=b.look==='Outline'&&!polygon?', border: Border.all(color: '+color(b.type==='Field'?b.ink:b.fill)+')':''
 child='Container(alignment: Alignment.'+alignment+', padding: const EdgeInsets.all('+(b.type==='Card'?12:b.type==='Field'?10:0)+'), decoration: BoxDecoration(color: '+bg+border+', borderRadius: BorderRadius.circular('+radius+')), child: '+child+')'
 if(b.type==='Button')child='Semantics(button: true, label: '+quote(label)+', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('+quote(b.message)+'))), child: '+child+'))'
 else if(b.type!=='Field')child='IgnorePointer(child: '+child+')'
 if(polygon&&b.look==='Outline')child='CustomPaint(foregroundPainter: OutlinePainter(PolygonClip(const ['+polygon.map(([x,y])=>'Offset('+x/100+', '+y/100+')').join(', ')+']), '+color(b.type==='Field'?b.ink:b.fill)+'), child: '+child+')'
 if(polygon)child='ClipPath(clipper: PolygonClip(const ['+polygon.map(([x,y])=>'Offset('+x/100+', '+y/100+')').join(', ')+']), child: '+child+')'
 else if(['Circle','Oval'].includes(b.shape))child='ClipOval(child: '+child+')'
 else child='ClipRRect(borderRadius: BorderRadius.circular('+radius+'), child: '+child+')'
 if(b.look==='Raised')child='Material(elevation: 4, color: Colors.transparent, child: '+child+')'
 return 'Positioned(left: '+b.x+', top: '+b.y+', width: '+b.w+', height: '+b.h+', child: '+child+'),'
 })
 const fonts=Object.entries(p.assets).filter(([id,a])=>a.kind==='font'&&p.blocks.some(b=>b.fontId===id))
 return `import 'package:flutter/material.dart';
${fonts.length||p.blocks.some(b=>b.iconId)?"import 'dart:convert';":''}
${fonts.length?"import 'dart:typed_data';\nimport 'package:flutter/services.dart';":''}
Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 ${fonts.map(([id,a])=>"await (FontLoader('SKCanvas_"+id+"')..addFont(Future.value(ByteData.sublistView(base64Decode('"+a.data.split(',')[1]+"'))))).load();").join('\n')}
 runApp(MaterialApp(title: ${quote(p.name)}, home: const SKCanvas()));
}
class SKCanvas extends StatelessWidget {
 const SKCanvas({super.key});
 @override
 Widget build(BuildContext context) => Scaffold(body: SafeArea(child:
 SingleChildScrollView(child: SingleChildScrollView(scrollDirection: Axis.horizontal,
 child: SizedBox(width: ${p.width}, height: ${p.height}, child: Stack(children: [
${children.join('\n')}
 ]))))));
}
class OutlinePainter extends CustomPainter {
 final PolygonClip clip;
 final Color color;
 OutlinePainter(this.clip, this.color);
 @override
 void paint(Canvas canvas, Size size) {
  canvas.drawPath(clip.getClip(size), Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 3);
 }
 @override
 bool shouldRepaint(OutlinePainter oldDelegate) => true;
}
class PolygonClip extends CustomClipper<Path> {
 final List<Offset> points;
 PolygonClip(this.points);
 @override
 Path getClip(Size size) => Path()..addPolygon(points.map((v) => Offset(v.dx*size.width,v.dy*size.height)).toList(),true);
 @override
 bool shouldReclip(PolygonClip oldClipper) => oldClipper.points != points;
}
`
}
if(typeof module!=='undefined')module.exports={validate,starter,types,block,command,update,dart,web,view,shapes,mount}
// Shared, serializable asset and collaboration rules.
function uid(){return globalThis.crypto?.randomUUID?.()||'id-'+Date.now().toString(36)+'-'+Math.random().toString(36).slice(2)}
function assetOK(a){
 if(!a||typeof a.name!=='string'||a.name.length>120||typeof a.data!=='string'||a.data.length>4500000)return false
 return a.kind==='font'?/^data:font\/(ttf|otf|woff2?);base64,[a-z0-9+/]+=*$/i.test(a.data):
 a.kind==='icon'&&/^data:image\/png;base64,[a-z0-9+/]+=*$/i.test(a.data)
}
function validKey(id){return typeof id==='string'&&/^[a-z0-9_-]{5,90}$/i.test(id)&&!(id in Object.prototype)}
function prepare(p){
 p.assets??={}
 if(typeof p.assets!=='object'||Array.isArray(p.assets))throw Error('Malformed assets')
 for(const [key,a] of Object.entries(p.assets))if(!validKey(key)||!assetOK(a))throw Error('Invalid asset')
 const seen=new Set()
 for(const b of p.blocks){
 b.id??=uid()
 if(!validKey(b.id)||seen.has(b.id))throw Error('Each layer needs a unique ID')
 seen.add(b.id)
 for(const kind of ['font','icon']){
 const id=b[kind+'Id']
 if(id&&(!validKey(id)||p.assets[id]?.kind!==kind))throw Error('Missing '+kind+' asset')
 }
 }
 return p
}
function pack(p,i,name){
 const b=p.blocks[i];if(!b)throw Error('Select a layer first.')
 const assets={}
 for(const id of [b.fontId,b.iconId])if(id)assets[id]=p.assets[id]
 return {format:'bogan-component-1',name:name||b.text||b.type,block:b,assets}
}
function checkPack(c){
 if(c?.format!=='bogan-component-1'||typeof c.name!=='string'||!c.name.trim()||c.name.length>2000)throw Error('Choose a SK_canvas_ZK_studios component file.')
 const data=validate({version:3,name:c.name,width:1,height:1,blocks:[c.block],assets:c.assets})
 return pack(data,0,c.name)
}
function addPack(p,c){
 c=checkPack(c)
 const q=structuredClone(p),b={...c.block,id:uid()}
 for(const kind of ['iconId','fontId']){
 const id=b[kind]
 if(id){
 const asset=c.assets[id],existing=Object.keys(q.assets).find(k=>q.assets[k].data===asset.data)
 b[kind]=existing||uid();q.assets[b[kind]]=asset
 }
 }
 b.x=Math.max(0,Math.min(24,q.width-b.w));b.y=Math.max(0,Math.min(24,q.height-b.h))
 q.blocks.push(b);return validate(q)
}
function same(a,b){return JSON.stringify(a)===JSON.stringify(b)}
function merge(base,mine,theirs){
 function pick(a,b,c){
 if(same(a,b))return c
 if(same(a,c)||same(b,c))return b
 throw Error('Both editors changed the same property.')
 }
 function fields(a,b,c){
 const result={}
 for(const k of new Set([...Object.keys(a),...Object.keys(b),...Object.keys(c)])){
 if(k==='__proto__')continue
 const value=pick(a[k],b[k],c[k]);if(value!==undefined)result[k]=value
 }
 return result
 }
 const ids=p=>p.blocks.map(b=>b.id)
 const [a,b,c]=[base,mine,theirs].map(p=>new Map(p.blocks.map(o=>[o.id,o])))
 const kept=ids(base).filter(id=>b.has(id)&&c.has(id))
 const order=pick(kept,ids(mine).filter(id=>kept.includes(id)),ids(theirs).filter(id=>kept.includes(id)))
 const blocks=[]
 for(const id of new Set([...order,...ids(theirs),...ids(mine)])){
 const v=a.has(id)&&b.has(id)&&c.has(id)?fields(a.get(id),b.get(id),c.get(id)):pick(a.get(id),b.get(id),c.get(id))
 if(v)blocks.push(v)
 }
 const meta=({name,width,height})=>({name,width,height})
 return validate({...theirs,...fields(meta(base),meta(mine),meta(theirs)),assets:fields(base.assets,mine.assets,theirs.assets),blocks})
}
if(typeof module!=='undefined')Object.assign(module.exports,{prepare,pack,checkPack,addPack,merge,uid,assetOK})
